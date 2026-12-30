-- =============================================================================
-- 09_aggregations.sql   (MySQL 8.0)
-- WHAT: the metrics the dashboard visualises, as SQL VIEWS.
-- A VIEW is a saved SELECT: it stores no data of its own, always reflects the
-- current fact table, and Power BI can read it like a table.
-- THE 5 REQUIRED METRICS ......................................................
--   1 vw_monthly_sales           total sales over time  (+ YoY growth)
--   2 vw_sales_by_department     sales by product category
--   3 vw_sales_by_store          sales by region (store)
--   3b vw_sales_by_customer_town sales by region (where members live) - map
--   4 vw_customer_acquisition    new loyalty members per month + rate
--   5 vw_aov_by_month / vw_average_order_value_overall
-- EXTRA METRICS FOR THE STORE-HEALTH STORY ...................................
--   vw_channel_mix, vw_payment_mix (SNAP), vw_private_label_by_month,
--   vw_daypart_heatmap, vw_top_products, vw_segment_summary, vw_kpi_summary
-- "sales" always means net_sales (after discounts, after returns).
-- =============================================================================

-- 1. TOTAL SALES OVER TIME + year-over-year growth --------------------------
-- LAG(x, 12) looks 12 rows back in month order = the same month last year.
-- This is a WINDOW FUNCTION: it adds a calculation across rows without
-- collapsing them the way GROUP BY does.
USE stopshop_baldwin;
DROP VIEW IF EXISTS vw_monthly_sales;
CREATE VIEW vw_monthly_sales AS
WITH m AS (
    SELECT d.year, d.month_num, d.month_name, d.`year_month`,
           ROUND(SUM(f.net_sales), 2)       AS net_sales,
           ROUND(SUM(f.gross_sales), 2)     AS gross_sales,
           ROUND(SUM(f.discount_amount), 2) AS discounts,
           ROUND(SUM(f.gross_margin), 2)    AS gross_margin,
           COUNT(DISTINCT f.order_id)       AS orders
    FROM fact_sales_lines f JOIN dim_date d ON f.order_date = d.date
    GROUP BY d.year, d.month_num, d.month_name, d.`year_month`
)
SELECT *,
       ROUND(100.0 * gross_margin / net_sales, 2)  AS gross_margin_pct,
       ROUND(net_sales / orders, 2)                AS avg_order_value,
       LAG(net_sales, 12) OVER (ORDER BY `year_month`) AS net_sales_last_year,
       ROUND(100.0 * (net_sales / LAG(net_sales, 12) OVER (ORDER BY `year_month`) - 1), 2) AS yoy_growth_pct
FROM m ORDER BY `year_month`;

-- 2. SALES BY DEPARTMENT ----------------------------------------------------
DROP VIEW IF EXISTS vw_sales_by_department;
CREATE VIEW vw_sales_by_department AS
SELECT p.department,
       ROUND(SUM(f.net_sales), 2)                                   AS net_sales,
       ROUND(100.0 * SUM(f.net_sales) / (SELECT SUM(net_sales) FROM fact_sales_lines), 2) AS pct_of_sales,
       ROUND(SUM(f.gross_margin), 2)                                AS gross_margin,
       ROUND(100.0 * SUM(f.gross_margin) / SUM(f.net_sales), 2)     AS gross_margin_pct,
       ROUND(100.0 * SUM(CASE WHEN p.is_private_label = 1 THEN f.net_sales ELSE 0 END) / SUM(f.net_sales), 2) AS private_label_pct
FROM fact_sales_lines f JOIN clean_products p ON f.product_id = p.product_id
GROUP BY p.department ORDER BY net_sales DESC;

-- 3. SALES BY STORE (region) -------------------------------------------------
DROP VIEW IF EXISTS vw_sales_by_store;
CREATE VIEW vw_sales_by_store AS
SELECT s.store_label, s.city_state, s.is_focus_store,
       ROUND(SUM(f.net_sales), 2)                                    AS net_sales,
       ROUND(100.0 * SUM(f.net_sales) / (SELECT SUM(net_sales) FROM fact_sales_lines), 2) AS pct_of_sales,
       COUNT(DISTINCT f.order_id)                                    AS orders,
       ROUND(SUM(f.net_sales) / COUNT(DISTINCT f.order_id), 2)       AS avg_order_value,
       ROUND(100.0 * SUM(f.gross_margin) / SUM(f.net_sales), 2)      AS gross_margin_pct,
       ROUND(100.0 * SUM(CASE WHEN f.is_online = 1 THEN f.net_sales ELSE 0 END) / SUM(f.net_sales), 2) AS online_pct,
       ROUND(100.0 * SUM(CASE WHEN f.is_snap = 1 THEN f.net_sales ELSE 0 END) / SUM(f.net_sales), 2)   AS snap_pct,
       ROUND(100.0 * SUM(CASE WHEN f.customer_id <> 0 THEN f.net_sales ELSE 0 END) / SUM(f.net_sales), 2) AS loyalty_pct
FROM fact_sales_lines f JOIN clean_stores s ON f.store_key = s.store_key
GROUP BY s.store_label, s.city_state, s.is_focus_store ORDER BY net_sales DESC;

-- 3b. SALES BY WHERE MEMBERS LIVE (map-friendly) ------------------------------
DROP VIEW IF EXISTS vw_sales_by_customer_town;
CREATE VIEW vw_sales_by_customer_town AS
SELECT CONCAT(c.home_town, ', NY') AS town,
       ROUND(SUM(f.net_sales), 2) AS net_sales,
       COUNT(DISTINCT f.customer_id) AS active_members,
       COUNT(DISTINCT f.order_id)    AS orders
FROM fact_sales_lines f JOIN dim_customer c ON f.customer_id = c.customer_id
WHERE f.customer_id <> 0
GROUP BY c.home_town ORDER BY net_sales DESC;

-- 4. CUSTOMER ACQUISITION RATE ------------------------------------------------
-- new_members = loyalty sign-ups that month (GROUP BY);
-- cumulative_members = running total (SUM() OVER (ORDER BY ...));
-- acquisition_rate_pct = new members / members that existed BEFORE the month.
-- NULLIF prevents divide-by-zero in the very first month.
DROP VIEW IF EXISTS vw_customer_acquisition;
CREATE VIEW vw_customer_acquisition AS
WITH s AS (
    SELECT signup_month AS `year_month`, COUNT(*) AS new_members
    FROM clean_customers WHERE signup_date IS NOT NULL GROUP BY signup_month
),
r AS (SELECT *, SUM(new_members) OVER (ORDER BY `year_month`) AS cumulative_members FROM s)
SELECT `year_month`, new_members, cumulative_members,
       ROUND(100.0 * new_members / NULLIF(cumulative_members - new_members, 0), 2) AS acquisition_rate_pct
FROM r ORDER BY `year_month`;

-- First-purchase view: members' first-ever trip in the data window (a second,
-- behaviour-based definition of "acquisition").
DROP VIEW IF EXISTS vw_first_purchase;
CREATE VIEW vw_first_purchase AS
WITH f AS (SELECT customer_id, MIN(order_date) AS first_order FROM fact_sales_lines WHERE customer_id <> 0 GROUP BY customer_id)
SELECT DATE_FORMAT(first_order, '%Y-%m') AS `year_month`, COUNT(*) AS first_time_buyers FROM f GROUP BY 1 ORDER BY 1;

-- 5. AVERAGE ORDER VALUE ------------------------------------------------------
-- AOV must be computed at ORDER level: first collapse line items to one row
-- per receipt, THEN average. Averaging line items would understate AOV.
DROP VIEW IF EXISTS vw_aov_by_month;
CREATE VIEW vw_aov_by_month AS
WITH o AS (SELECT order_id, order_date, SUM(net_sales) AS order_total, COUNT(*) AS items FROM fact_sales_lines GROUP BY order_id, order_date)
SELECT DATE_FORMAT(order_date, '%Y-%m') AS `year_month`, ROUND(AVG(order_total), 2) AS avg_order_value,
       ROUND(AVG(items), 2) AS avg_items_per_order, COUNT(*) AS orders
FROM o GROUP BY 1 ORDER BY 1;

DROP VIEW IF EXISTS vw_average_order_value_overall;
CREATE VIEW vw_average_order_value_overall AS
WITH o AS (SELECT order_id, SUM(net_sales) AS order_total FROM fact_sales_lines GROUP BY order_id)
SELECT ROUND(AVG(order_total), 2) AS avg_order_value, COUNT(*) AS total_orders FROM o;

-- EXTRAS ------------------------------------------------------------------------
DROP VIEW IF EXISTS vw_channel_mix;
CREATE VIEW vw_channel_mix AS
SELECT DATE_FORMAT(order_date, '%Y-%m') AS `year_month`, channel,
       ROUND(SUM(net_sales),2) AS net_sales,
       ROUND(100.0 * SUM(net_sales) / SUM(SUM(net_sales)) OVER (PARTITION BY DATE_FORMAT(order_date, '%Y-%m')), 2) AS pct_of_month
FROM fact_sales_lines GROUP BY 1, 2 ORDER BY 1, 2;

DROP VIEW IF EXISTS vw_payment_mix;
CREATE VIEW vw_payment_mix AS
SELECT DATE_FORMAT(order_date, '%Y-%m') AS `year_month`, payment_type,
       ROUND(SUM(net_sales),2) AS net_sales,
       ROUND(100.0 * SUM(net_sales) / SUM(SUM(net_sales)) OVER (PARTITION BY DATE_FORMAT(order_date, '%Y-%m')), 2) AS pct_of_month
FROM fact_sales_lines GROUP BY 1, 2 ORDER BY 1, 2;

DROP VIEW IF EXISTS vw_private_label_by_month;
CREATE VIEW vw_private_label_by_month AS
SELECT DATE_FORMAT(f.order_date, '%Y-%m') AS `year_month`,
       ROUND(100.0 * SUM(CASE WHEN p.is_private_label = 1 THEN f.net_sales ELSE 0 END) / SUM(f.net_sales), 2) AS private_label_pct,
       ROUND(100.0 * SUM(CASE WHEN p.is_private_label = 1 THEN f.gross_margin ELSE 0 END) / NULLIF(SUM(CASE WHEN p.is_private_label = 1 THEN f.net_sales ELSE 0 END),0), 2) AS private_label_margin_pct,
       ROUND(100.0 * SUM(CASE WHEN p.is_private_label = 0 THEN f.gross_margin ELSE 0 END) / NULLIF(SUM(CASE WHEN p.is_private_label = 0 THEN f.net_sales ELSE 0 END),0), 2) AS national_brand_margin_pct
FROM fact_sales_lines f JOIN clean_products p ON f.product_id = p.product_id GROUP BY 1 ORDER BY 1;

DROP VIEW IF EXISTS vw_daypart_heatmap;
CREATE VIEW vw_daypart_heatmap AS
SELECT d.day_of_week, d.day_of_week_num, f.daypart,
       ROUND(SUM(f.net_sales), 2) AS net_sales, COUNT(DISTINCT f.order_id) AS orders
FROM fact_sales_lines f JOIN dim_date d ON f.order_date = d.date
GROUP BY 1, 2, 3 ORDER BY 2, 3;

DROP VIEW IF EXISTS vw_top_products;
CREATE VIEW vw_top_products AS
SELECT p.product_name, p.brand_type, p.department,
       ROUND(SUM(f.net_sales), 2) AS net_sales, ROUND(SUM(f.gross_margin), 2) AS gross_margin
FROM fact_sales_lines f JOIN clean_products p ON f.product_id = p.product_id
GROUP BY p.product_id, p.product_name, p.brand_type, p.department ORDER BY net_sales DESC LIMIT 25;

DROP VIEW IF EXISTS vw_segment_summary;
CREATE VIEW vw_segment_summary AS
SELECT c.segment, COUNT(DISTINCT c.customer_id) AS members,
       ROUND(SUM(f.net_sales), 2) AS net_sales,
       ROUND(100.0 * SUM(f.net_sales) / (SELECT SUM(net_sales) FROM fact_sales_lines), 2) AS pct_of_total_sales,
       ROUND(SUM(f.net_sales) / COUNT(DISTINCT c.customer_id), 2) AS spend_per_member
FROM dim_customer c JOIN fact_sales_lines f ON f.customer_id = c.customer_id
WHERE c.customer_id <> 0          -- guests have no member profile, so they are not a segment
GROUP BY c.segment ORDER BY net_sales DESC;

-- KPI SUMMARY (one row): the numbers behind "Predicted vs Achieved targets" ----
DROP VIEW IF EXISTS vw_kpi_summary;
CREATE VIEW vw_kpi_summary AS
SELECT
    ROUND(SUM(f.net_sales), 2)                                                         AS total_net_sales,
    COUNT(DISTINCT f.order_id)                                                         AS total_orders,
    ROUND(SUM(f.net_sales) / COUNT(DISTINCT f.order_id), 2)                            AS avg_order_value,
    ROUND(100.0 * SUM(f.gross_margin) / SUM(f.net_sales), 2)                           AS gross_margin_pct,
    ROUND(100.0 * SUM(CASE WHEN f.is_online = 1 THEN f.net_sales ELSE 0 END) / SUM(f.net_sales), 2) AS online_share_pct,
    ROUND(100.0 * SUM(CASE WHEN p.is_private_label = 1 THEN f.net_sales ELSE 0 END) / SUM(f.net_sales), 2) AS private_label_share_pct,
    ROUND(100.0 * SUM(CASE WHEN f.is_snap = 1 THEN f.net_sales ELSE 0 END) / SUM(f.net_sales), 2) AS snap_share_pct,
    ROUND(100.0 * SUM(CASE WHEN f.customer_id <> 0 THEN f.net_sales ELSE 0 END) / SUM(f.net_sales), 2) AS loyalty_share_pct,
    ROUND(100.0 * (SUM(CASE WHEN f.order_date BETWEEN '2026-01-01' AND '2026-09-30' THEN f.net_sales END)
                 / SUM(CASE WHEN f.order_date BETWEEN '2025-01-01' AND '2025-09-30' THEN f.net_sales END) - 1), 2) AS ytd_sales_growth_pct,
    (SELECT ROUND(AVG(new_members), 1) FROM vw_customer_acquisition WHERE `year_month` BETWEEN '2025-01' AND '2026-09') AS avg_new_members_per_month
FROM fact_sales_lines f JOIN clean_products p ON f.product_id = p.product_id;

-- MYSQL NOTE: YEAR_MONTH is a RESERVED WORD in MySQL (it is a date-unit keyword), so every
-- time we use it as a column name it is wrapped in backticks:  `year_month`
-- Other reserved words you may meet as column names: ORDER, GROUP, RANK, ROWS, KEY, INDEX.
