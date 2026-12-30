-- =============================================================================
-- 04_clean_orders.sql   (MySQL 8.0)
-- WHAT: builds clean_orders (one row per shopping trip / receipt).
-- Handles the "normalize date AND TIME formats" requirement of the project:
--  * OrderDate: 3 text formats  -> ISO 'YYYY-MM-DD'.
--  * OrderTime: 3 text formats ("14:35:22", "2:35 PM", "14:35") -> 24-hour
--    'HH:MM:SS' (a real TIME value). 12-hour clock needs care: 12 AM = hour 0, 12 PM = hour 12,
--    any other PM hour = hour + 12.  A few times are garbage ("99:99"); we set
--    those to NULL and mark time as 'Unknown'. We do NOT drop the order: the
--    sale really happened, only one non-essential field is broken. Lesson:
--    never delete revenue because a secondary column is bad.
--  * Channel / PaymentType: messy labels -> canonical lists ("EBT" and
--    "SNAP/EBT" are the same tender; "Card" = "Credit/Debit").
--  * Missing CustomerID is NOT an error here: ~22% of trips are shoppers who
--    did not scan a loyalty card. That is a *valid* null ("does not apply"),
--    different from a value that should exist but got lost. We keep the order,
--    keep customer_id NULL, and add is_guest_order = 1.
--  * ~0.8% duplicated order header rows (system re-sync) removed with
--    ROW_NUMBER().
-- Derived helper columns for analysis: order_hour, daypart, is_online, is_snap.
-- =============================================================================
USE stopshop_baldwin;
DROP TABLE IF EXISTS clean_orders;
CREATE TABLE clean_orders AS
WITH base AS (
    SELECT
        CAST(OrderID AS SIGNED)                  AS order_id,
        CONCAT('S', TRIM(StoreNumber))           AS store_key,
        NULLIF(TRIM(CustomerID), '')             AS cust_raw,
        TRIM(OrderDate)                          AS od,
        TRIM(OrderTime)                          AS ot,
        UPPER(TRIM(Channel))                     AS channel_key,
        UPPER(TRIM(PaymentType))                 AS pay_key,
        ROW_NUMBER() OVER (PARTITION BY OrderID ORDER BY rid) AS rn
    FROM raw_orders
),
t1 AS (   -- step 1: pull the hour out of whichever time format we have
    SELECT *,
        CASE
            WHEN ot REGEXP '^[0-2][0-9]:[0-5][0-9]:[0-5][0-9]$' THEN CAST(SUBSTRING(ot,1,2) AS SIGNED)   -- 14:35:22
            WHEN ot REGEXP '^[0-2][0-9]:[0-5][0-9]$'            THEN CAST(SUBSTRING(ot,1,2) AS SIGNED)   -- 14:35
            WHEN ot REGEXP '^[0-9]{1,2}:[0-5][0-9] [AaPp][Mm]$' THEN                                   -- 2:35 PM
                 CASE WHEN UPPER(RIGHT(ot,2)) = 'PM' AND CAST(SUBSTRING_INDEX(ot,':',1) AS SIGNED) < 12
                           THEN CAST(SUBSTRING_INDEX(ot,':',1) AS SIGNED) + 12
                      WHEN UPPER(RIGHT(ot,2)) = 'AM' AND CAST(SUBSTRING_INDEX(ot,':',1) AS SIGNED) = 12
                           THEN 0
                      ELSE CAST(SUBSTRING_INDEX(ot,':',1) AS SIGNED) END
            ELSE NULL END AS hh,
        CASE
            WHEN ot REGEXP '^[0-2][0-9]:[0-5][0-9]'             THEN CAST(SUBSTRING(ot,4,2) AS SIGNED)
            WHEN ot REGEXP '^[0-9]{1,2}:[0-5][0-9] [AaPp][Mm]$' THEN CAST(SUBSTRING(SUBSTRING_INDEX(ot,':',-1),1,2) AS SIGNED)
            ELSE NULL END AS mm,
        CASE WHEN ot REGEXP '^[0-2][0-9]:[0-5][0-9]:[0-5][0-9]$' THEN CAST(SUBSTRING(ot,7,2) AS SIGNED) ELSE 0 END AS ss
    FROM base WHERE rn = 1
),
t2 AS (   -- step 2: reject impossible hours (e.g. "24:30"), keep valid ones
    SELECT *, CASE WHEN hh BETWEEN 0 AND 23 AND mm IS NOT NULL THEN hh END AS hour24 FROM t1
)
SELECT
    order_id,
    store_key,
    CAST(cust_raw AS SIGNED)                                    AS customer_id,
    CASE WHEN cust_raw IS NULL THEN 1 ELSE 0 END                AS is_guest_order,
    CASE
        WHEN od REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'    THEN STR_TO_DATE(od, '%Y-%m-%d')
        WHEN od REGEXP '^[0-9]{2}/[0-9]{2}/[0-9]{4}$'    THEN STR_TO_DATE(od, '%m/%d/%Y')
        WHEN od REGEXP '^[0-9]{2}-[A-Za-z]{3}-[0-9]{4}$' THEN STR_TO_DATE(od, '%d-%b-%Y')
        ELSE NULL END                                           AS order_date,
    CASE WHEN hour24 IS NOT NULL THEN MAKETIME(hour24, mm, ss) END AS order_time,
    hour24                                                      AS order_hour,
    CASE WHEN hour24 IS NULL THEN 'Unknown'
         WHEN hour24 < 9  THEN '1 Early Morning (6-9)'
         WHEN hour24 < 12 THEN '2 Late Morning (9-12)'
         WHEN hour24 < 16 THEN '3 Afternoon (12-4)'
         WHEN hour24 < 19 THEN '4 Evening Rush (4-7)'
         ELSE                  '5 Night (7-10)' END             AS daypart,
    CASE channel_key WHEN 'IN-STORE' THEN 'In-Store' WHEN 'PICKUP' THEN 'Pickup'
                     WHEN 'DELIVERY' THEN 'Delivery' ELSE 'Unknown' END AS channel,
    CASE WHEN channel_key IN ('PICKUP','DELIVERY') THEN 1 ELSE 0 END    AS is_online,
    CASE
        WHEN pay_key IN ('SNAP/EBT','EBT','SNAP') THEN 'SNAP/EBT'
        WHEN pay_key IN ('CREDIT/DEBIT','CARD')   THEN 'Credit/Debit'
        WHEN pay_key = 'CASH'                      THEN 'Cash'
        WHEN pay_key = 'MOBILE WALLET'             THEN 'Mobile Wallet'
        WHEN pay_key = 'GIFT CARD'                 THEN 'Gift Card'
        ELSE 'Unknown' END                                      AS payment_type,
    CASE WHEN pay_key IN ('SNAP/EBT','EBT','SNAP') THEN 1 ELSE 0 END    AS is_snap
FROM t2;
CREATE UNIQUE INDEX idx_clean_orders_id ON clean_orders(order_id);
