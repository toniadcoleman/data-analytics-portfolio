-- =============================================================================
-- 02_clean_products.sql   (MySQL 8.0)
-- WHAT: builds clean_products (the PRODUCT dimension).
-- WHY each step:
--  1. Department text is messy ("DAIRY & EGGS", " frozen ", "Meat and Seafood").
--     We upper-case + trim, convert " AND " to " & ", then map to ONE spelling.
--  2. Blank SubCategory -> NULL (empty string and "no data" are different in SQL),
--     then labelled 'Unspecified' so charts show a readable name, not a blank.
--  3. The catalog export logged some PRICE CHANGES as a brand-new row with the
--     same ProductID. Two rows for one product would DOUBLE-COUNT sales the
--     moment we JOIN. ROW_NUMBER() numbers the rows within each ProductID,
--     newest LastUpdated first, and we keep rn = 1 (the current record).
--  4. We must PARSE the date BEFORE ranking: "10/24/2025" vs "2025-06-01" vs
--     "11-Jan-2025" do not sort chronologically as text, but ISO 'YYYY-MM-DD'
--     does. (A classic bug: ranking on the raw text silently keeps the wrong row.)
--  5. is_private_label (1/0) is a flag Power BI can sum/average easily.
-- THE DATE-PARSING PATTERN (reused in every script):
--   REGEXP tests the *shape* of the text, then STR_TO_DATE(text, format) converts it:
--     '2025-06-01'   (YYYY-MM-DD)  -> format '%Y-%m-%d'
--     '06/01/2025'   (MM/DD/YYYY)  -> format '%m/%d/%Y'
--     '01-Jun-2025'  (DD-Mon-YYYY) -> format '%d-%b-%Y'
--   Anything unrecognised becomes NULL (we flag it, we never guess).
--   The result is a real DATE, which sorts and compares correctly in MySQL.
-- =============================================================================
USE stopshop_baldwin;
DROP TABLE IF EXISTS clean_products;
CREATE TABLE clean_products AS
WITH parsed AS (
    SELECT
        rid,
        CAST(ProductID AS SIGNED)                             AS product_id,
        TRIM(ProductName)                                     AS product_name,
        REPLACE(UPPER(TRIM(Department)), ' AND ', ' & ')      AS dept_key,
        NULLIF(TRIM(SubCategory), '')                         AS subcategory,
        TRIM(BrandType)                                       AS brand_type,
        LOWER(TRIM(UnitOfMeasure))                            AS unit_of_measure,
        CAST(ListPrice AS DECIMAL(10,2))                      AS list_price,
        CAST(UnitCost  AS DECIMAL(10,2))                      AS unit_cost,
        CASE
            WHEN TRIM(LastUpdated) REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'      THEN STR_TO_DATE(TRIM(LastUpdated), '%Y-%m-%d')
            WHEN TRIM(LastUpdated) REGEXP '^[0-9]{2}/[0-9]{2}/[0-9]{4}$'      THEN STR_TO_DATE(TRIM(LastUpdated), '%m/%d/%Y')
            WHEN TRIM(LastUpdated) REGEXP '^[0-9]{2}-[A-Za-z]{3}-[0-9]{4}$'   THEN STR_TO_DATE(TRIM(LastUpdated), '%d-%b-%Y')
            ELSE NULL END                                     AS last_updated
    FROM raw_products
),
ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY product_id ORDER BY last_updated DESC, rid) AS rn
    FROM parsed
)
SELECT
    product_id, product_name,
    CASE dept_key
        WHEN 'PRODUCE'               THEN 'Produce'
        WHEN 'MEAT & SEAFOOD'        THEN 'Meat & Seafood'
        WHEN 'DAIRY & EGGS'          THEN 'Dairy & Eggs'
        WHEN 'BAKERY'                THEN 'Bakery'
        WHEN 'DELI & PREPARED FOODS' THEN 'Deli & Prepared Foods'
        WHEN 'FROZEN'                THEN 'Frozen'
        WHEN 'CENTER STORE'          THEN 'Center Store'
        WHEN 'BEVERAGES'             THEN 'Beverages'
        WHEN 'HEALTH & BEAUTY'       THEN 'Health & Beauty'
        WHEN 'HOUSEHOLD'             THEN 'Household'
        ELSE 'Unknown' END                                    AS department,
    COALESCE(subcategory, 'Unspecified')                      AS subcategory,
    brand_type,
    CASE WHEN brand_type = 'Private Label' THEN 1 ELSE 0 END  AS is_private_label,
    unit_of_measure,
    list_price, unit_cost, last_updated
FROM ranked WHERE rn = 1;
CREATE UNIQUE INDEX idx_clean_products_id ON clean_products(product_id);
