-- =============================================================================
-- 01_clean_stores.sql   (MySQL 8.0)
-- WHAT: builds clean_stores (the STORE dimension) from raw_stores.
-- WHY:
--  * City/State arrive in mixed case ("OCEANSIDE", "ny", "New York"). If left
--    alone, a chart grouped by city would split one place into several bars.
--    We standardise with TRIM + UPPER + a CASE mapping to canonical values.
--  * StoreNumber "0577" has a LEADING ZERO. Excel, Power BI and many tools
--    silently turn "0577" into the number 577. We therefore build a TEXT key,
--    store_key = 'S0577', that can never lose its zero. Lesson: identifiers are
--    labels, not numbers - never do arithmetic on them.
--  * store_label = 'Oceanside #0577' because two stores share the city
--    "Oceanside"; the number makes every bar on a chart unambiguous.
-- MYSQL NOTE: in MySQL the || symbol means OR, NOT "glue text together".
--    Use CONCAT(a, b) to join text (SQLite and PostgreSQL use || for this).
-- =============================================================================
USE stopshop_baldwin;
DROP TABLE IF EXISTS clean_stores;
CREATE TABLE clean_stores AS
WITH s AS (
    SELECT
        TRIM(StoreNumber)                               AS store_number,
        TRIM(StoreName)                                 AS store_name,
        TRIM(Address)                                   AS address,
        CASE UPPER(TRIM(City))
            WHEN 'BALDWIN'    THEN 'Baldwin'
            WHEN 'OCEANSIDE'  THEN 'Oceanside'
            WHEN 'MERRICK'    THEN 'Merrick'
            WHEN 'LONG BEACH' THEN 'Long Beach'
            ELSE 'Unknown' END                          AS city,
        CASE WHEN UPPER(TRIM(State)) IN ('NY','NEW YORK') THEN 'NY' ELSE 'Unknown' END AS state,
        TRIM(ZIP)                                       AS zip,
        CAST(NULLIF(TRIM(Latitude),  '') AS DECIMAL(10,7)) AS latitude,
        CAST(NULLIF(TRIM(Longitude), '') AS DECIMAL(10,7)) AS longitude
    FROM raw_stores
)
SELECT
    CONCAT('S', store_number)                           AS store_key,
    store_number,
    store_name,
    address,
    city,
    state,
    zip,
    CONCAT(city, ', ', state)                           AS city_state,
    CONCAT(city, ' #', store_number)                    AS store_label,
    CASE WHEN store_number = '2577' THEN 1 ELSE 0 END   AS is_focus_store,   -- the Baldwin store
    latitude,
    longitude
FROM s;
CREATE UNIQUE INDEX idx_clean_stores_key ON clean_stores(store_key);
