-- =============================================================================
-- 05_clean_order_items.sql   (MySQL 8.0)
-- WHAT: builds clean_order_items (one row per product scanned on a receipt).
-- Data-quality issues handled (each one is counted in data_quality_summary):
--  1. DISCOUNT column mixes three formats: "0.75" (dollars), "$0.75" (dollars)
--     and "15%" (percent), plus blanks. We convert everything to a single
--     numeric column, discount_amount, in DOLLARS: a percent is multiplied by
--     the line's gross value; blank = no discount.
--  2. NEGATIVE unit price (entry error)      -> ABS() and flagged.
--  3. ZERO quantity (nothing was sold)        -> flagged, EXCLUDED later.
--  4. QUANTITY OUTLIERS (>50 units on one line, e.g. 213 cans of tuna) are
--     fat-finger errors -> flagged, EXCLUDED later. How we chose 50: normal
--     lines are 1-10 units (or 0.4-3.5 lb for weighed items), so 50 is far
--     outside normal while still safe for a legitimate bulk purchase.
--  5. NEGATIVE quantity = a RETURN. Different from an error: it is a real event
--     that must stay and net against sales, otherwise sales are overstated.
--     Flagged is_return = 1; its discount keeps the same (negative) sign.
-- Money columns are computed in the fact table (06) so this table stays a
-- faithful, typed copy of what happened on the receipt.
-- =============================================================================
USE stopshop_baldwin;
DROP TABLE IF EXISTS clean_order_items;
CREATE TABLE clean_order_items AS
WITH x AS (
    SELECT
        CAST(OrderItemID AS SIGNED)             AS order_item_id,
        CAST(OrderID AS SIGNED)                 AS order_id,
        CAST(ProductID AS SIGNED)               AS product_id,
        CAST(Quantity AS DECIMAL(12,3))         AS quantity,
        CAST(UnitPriceAtSale AS DECIMAL(12,4))  AS price_raw,
        CAST(UnitCostAtSale AS DECIMAL(12,4))   AS unit_cost,
        TRIM(Discount)                          AS d
    FROM raw_order_items
)
SELECT
    order_item_id, order_id, product_id, quantity,
    ABS(price_raw)                                              AS unit_price,
    unit_cost,
    CASE WHEN d = ''            THEN 'none'
         WHEN RIGHT(d, 1) = '%' THEN 'percent'
         ELSE 'dollar' END                                      AS discount_type,
    -- dollar amount of discount for the line, same sign as quantity
    CASE WHEN d = '' THEN 0.0
         WHEN RIGHT(d, 1) = '%'
              THEN ROUND(ABS(quantity) * ABS(price_raw) * CAST(REPLACE(d,'%','') AS DECIMAL(12,4)) / 100.0, 2)
         ELSE CAST(REPLACE(d,'$','') AS DECIMAL(12,4)) END
         * CASE WHEN quantity < 0 THEN -1 ELSE 1 END            AS discount_amount,
    CASE WHEN price_raw < 0     THEN 1 ELSE 0 END               AS was_negative_price,
    CASE WHEN quantity < 0      THEN 1 ELSE 0 END               AS is_return,
    CASE WHEN quantity = 0      THEN 1 ELSE 0 END               AS is_zero_qty_error,
    CASE WHEN ABS(quantity) > 50 THEN 1 ELSE 0 END              AS is_qty_outlier
FROM x;
CREATE INDEX idx_items_order   ON clean_order_items(order_id);
CREATE INDEX idx_items_product ON clean_order_items(product_id);
