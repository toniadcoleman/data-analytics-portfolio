-- =============================================================================
-- 06_build_fact_table.sql   (MySQL 8.0)   (the heart of the star schema)
-- WHAT: joins the cleaned tables into ONE fact table, fact_sales_lines -
--       one row per product line on a receipt - holding the numbers
--       (quantity, gross sales, discount, net sales, cost, gross margin) plus
--       keys that point to each dimension (store, product, customer, date).
--
-- WHY THE JOIN TYPES MATTER (the key lesson of this file):
--  * order_items INNER JOIN orders: a receipt line cannot exist without its
--    parent receipt, so INNER JOIN is correct.
--  * order_items INNER JOIN products: ~0.5% of lines reference ProductID 99999,
--    which is not in the catalog (an "orphan" key). With no department/price we
--    cannot classify them, so INNER JOIN drops them - and we COUNT exactly how
--    many in data_quality_summary so nothing disappears silently.
--  * orders INNER JOIN stores: every sale must belong to a known store.
--  * Guest orders (no loyalty card): customer_id is replaced by 0, an
--    "Unknown member" key. The dimension table will contain a row for 0
--    labelled "Guest / Non-member". WHY: a NULL key breaks the relationship
--    in Power BI (shows as blank) and invites accidental INNER JOINs that
--    would delete ~22% of revenue. A standard star-schema practice is the
--    "unknown member" row.
--
-- MEASURES (all in dollars):
--    gross_sales  = quantity * unit_price          (before discounts)
--    net_sales    = gross_sales - discount_amount  (what the customer paid) <- "sales"
--    cost_amount  = quantity * unit_cost_at_sale
--    gross_margin = net_sales - cost_amount
-- Returns (negative quantity) produce NEGATIVE values and net against sales.
--
-- Rows with zero quantity or quantity outliers are EXCLUDED (not real events).
-- A bad TIME is not a reason to exclude a sale, so those rows stay in.
-- =============================================================================
USE stopshop_baldwin;
DROP TABLE IF EXISTS fact_sales_lines;
CREATE TABLE fact_sales_lines AS
SELECT
    oi.order_item_id,
    oi.order_id,
    o.order_date,
    o.order_time,
    o.order_hour,
    o.daypart,
    o.store_key,
    COALESCE(o.customer_id, 0)                          AS customer_id,
    oi.product_id,
    o.channel,
    o.is_online,
    o.payment_type,
    o.is_snap,
    o.is_guest_order,
    oi.quantity,
    oi.unit_price,
    ROUND(oi.quantity * oi.unit_price, 2)                               AS gross_sales,
    oi.discount_amount,
    ROUND(oi.quantity * oi.unit_price - oi.discount_amount, 2)          AS net_sales,
    ROUND(oi.quantity * oi.unit_cost, 2)                                AS cost_amount,
    ROUND(oi.quantity * oi.unit_price - oi.discount_amount
          - oi.quantity * oi.unit_cost, 2)                              AS gross_margin,
    oi.is_return
FROM clean_order_items oi
INNER JOIN clean_orders   o ON oi.order_id   = o.order_id
INNER JOIN clean_products p ON oi.product_id = p.product_id
INNER JOIN clean_stores   s ON o.store_key   = s.store_key
WHERE oi.is_zero_qty_error = 0
  AND oi.is_qty_outlier    = 0
  AND o.order_date IS NOT NULL;

CREATE INDEX idx_fact_date     ON fact_sales_lines(order_date);
CREATE INDEX idx_fact_store    ON fact_sales_lines(store_key);
CREATE INDEX idx_fact_product  ON fact_sales_lines(product_id);
CREATE INDEX idx_fact_customer ON fact_sales_lines(customer_id);
CREATE INDEX idx_fact_order    ON fact_sales_lines(order_id);

-- -----------------------------------------------------------------------------
-- DATA-QUALITY SUMMARY: the audit trail. Every raw row is accounted for.
-- -----------------------------------------------------------------------------
DROP TABLE IF EXISTS data_quality_summary;
CREATE TABLE data_quality_summary (sort_no INT, check_name VARCHAR(200), row_count BIGINT, treatment VARCHAR(300));
INSERT INTO data_quality_summary VALUES
 (1,  'raw_customers rows',                                (SELECT COUNT(*) FROM raw_customers), 'as received'),
 (2,  'clean_customers rows',                              (SELECT COUNT(*) FROM clean_customers), 'duplicates removed (ROW_NUMBER)'),
 (3,  'raw_products rows',                                 (SELECT COUNT(*) FROM raw_products), 'as received'),
 (4,  'clean_products rows',                               (SELECT COUNT(*) FROM clean_products), 'price-update duplicates collapsed to latest'),
 (5,  'raw_orders rows',                                   (SELECT COUNT(*) FROM raw_orders), 'as received'),
 (6,  'clean_orders rows',                                 (SELECT COUNT(*) FROM clean_orders), 'duplicate headers removed (ROW_NUMBER)'),
 (7,  'orders with no loyalty ID (guest) - VALID null',    (SELECT COUNT(*) FROM clean_orders WHERE is_guest_order = 1), 'kept; customer_id set to 0 (Unknown member)'),
 (8,  'orders with unparseable time (e.g. 99:99)',         (SELECT COUNT(*) FROM clean_orders WHERE order_hour IS NULL), 'kept; daypart = Unknown'),
 (9,  'raw_order_items rows',                              (SELECT COUNT(*) FROM raw_order_items), 'as received'),
 (10, 'items: zero quantity (entry error)',                (SELECT COUNT(*) FROM clean_order_items WHERE is_zero_qty_error = 1), 'EXCLUDED from fact'),
 (11, 'items: quantity outlier (>50 units)',               (SELECT COUNT(*) FROM clean_order_items WHERE is_qty_outlier = 1), 'EXCLUDED from fact'),
 (12, 'items: negative price corrected',                   (SELECT COUNT(*) FROM clean_order_items WHERE was_negative_price = 1), 'kept; ABS() applied'),
 (13, 'items: returns (negative quantity) - VALID',        (SELECT COUNT(*) FROM clean_order_items WHERE is_return = 1), 'kept; nets against sales'),
 (14, 'items: orphan ProductID not in catalog',            (SELECT COUNT(*) FROM clean_order_items i LEFT JOIN clean_products p ON i.product_id = p.product_id WHERE p.product_id IS NULL), 'EXCLUDED via INNER JOIN'),
 (15, 'items: discount given as percent ("15%")',          (SELECT COUNT(*) FROM clean_order_items WHERE discount_type = 'percent'), 'converted to dollars'),
 (16, 'items: discount given as dollars',                  (SELECT COUNT(*) FROM clean_order_items WHERE discount_type = 'dollar'), 'standardised'),
 (17, 'items: blank discount',                             (SELECT COUNT(*) FROM clean_order_items WHERE discount_type = 'none'), 'treated as $0'),
 (18, 'items on duplicate-removed orders (no parent order)',(SELECT COUNT(*) FROM clean_order_items i LEFT JOIN clean_orders o ON i.order_id = o.order_id WHERE o.order_id IS NULL), 'EXCLUDED via INNER JOIN'),
 (19, 'fact_sales_lines rows (final, analysis-ready)',     (SELECT COUNT(*) FROM fact_sales_lines), 'loaded to Power BI');
