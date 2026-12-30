-- =============================================================================
-- 03_clean_customers.sql   (MySQL 8.0)
-- WHAT: builds clean_customers from the loyalty-member export.
-- WHY each step:
--  * SignupDate arrives in 3 formats -> parsed to ISO 'YYYY-MM-DD' (see the
--    date pattern explained in 02_clean_products.sql).
--  * HomeTown has mixed case/whitespace -> mapped to canonical town names so a
--    map or bar chart shows ONE "Baldwin", not "Baldwin", "BALDWIN", " baldwin ".
--  * HouseholdSize is blank for ~5% of members. We keep NULL (we do NOT invent
--    a value). Rule of thumb: impute (fill in) only when you can defend it;
--    here the field is optional and not used in any required metric.
--  * ~2% of customers were entered twice (same CustomerID, different text
--    formatting). ROW_NUMBER() OVER (PARTITION BY CustomerID ...) numbers the
--    copies; keeping rn = 1 leaves exactly one row per member. If we skipped
--    this, every JOIN to customers would duplicate their sales.
-- =============================================================================
USE stopshop_baldwin;
DROP TABLE IF EXISTS clean_customers;
CREATE TABLE clean_customers AS
WITH n AS (
    SELECT
        CAST(CustomerID AS SIGNED)                         AS customer_id,
        UPPER(TRIM(HomeTown))                              AS town_key,
        CAST(NULLIF(TRIM(HouseholdSize), '') AS SIGNED)    AS household_size,
        CASE
            WHEN TRIM(SignupDate) REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'    THEN STR_TO_DATE(TRIM(SignupDate), '%Y-%m-%d')
            WHEN TRIM(SignupDate) REGEXP '^[0-9]{2}/[0-9]{2}/[0-9]{4}$'    THEN STR_TO_DATE(TRIM(SignupDate), '%m/%d/%Y')
            WHEN TRIM(SignupDate) REGEXP '^[0-9]{2}-[A-Za-z]{3}-[0-9]{4}$' THEN STR_TO_DATE(TRIM(SignupDate), '%d-%b-%Y')
            ELSE NULL END                                  AS signup_date,
        ROW_NUMBER() OVER (PARTITION BY CAST(CustomerID AS SIGNED) ORDER BY rid) AS rn
    FROM raw_customers
    WHERE TRIM(CustomerID) <> ''
)
SELECT
    customer_id,
    CASE town_key
        WHEN 'BALDWIN'          THEN 'Baldwin'
        WHEN 'BALDWIN HARBOR'   THEN 'Baldwin Harbor'
        WHEN 'FREEPORT'         THEN 'Freeport'
        WHEN 'ROOSEVELT'        THEN 'Roosevelt'
        WHEN 'UNIONDALE'        THEN 'Uniondale'
        WHEN 'HEMPSTEAD'        THEN 'Hempstead'
        WHEN 'OCEANSIDE'        THEN 'Oceanside'
        WHEN 'EAST ROCKAWAY'    THEN 'East Rockaway'
        WHEN 'ROCKVILLE CENTRE' THEN 'Rockville Centre'
        WHEN 'ISLAND PARK'      THEN 'Island Park'
        WHEN 'LONG BEACH'       THEN 'Long Beach'
        WHEN 'MERRICK'          THEN 'Merrick'
        WHEN 'BELLMORE'         THEN 'Bellmore'
        WHEN 'WANTAGH'          THEN 'Wantagh'
        WHEN 'NORTH MERRICK'    THEN 'North Merrick'
        WHEN 'LIDO BEACH'       THEN 'Lido Beach'
        WHEN 'POINT LOOKOUT'    THEN 'Point Lookout'
        ELSE 'Other' END                                   AS home_town,
    household_size,
    signup_date,
    DATE_FORMAT(signup_date, '%Y-%m')                      AS signup_month
FROM n WHERE rn = 1;
CREATE UNIQUE INDEX idx_clean_customers_id ON clean_customers(customer_id);
