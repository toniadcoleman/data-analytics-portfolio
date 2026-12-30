-- =============================================================================
-- 11_verify_results.sql   (MySQL 8.0)
-- WHAT: (A) self-checks that the pipeline produced the expected results, and
--       (B) the five required metric queries.
-- HOW:  run one statement at a time in MySQL Workbench (Ctrl+Enter).
-- =============================================================================
USE stopshop_baldwin;

-- ---------- (A) SELF-CHECKS -------------------------------------------------
-- A1. Row counts at every stage. Expected: 385064 raw lines -> 381750 fact rows.
SELECT check_name, row_count, treatment FROM data_quality_summary ORDER BY sort_no;

-- A2. The headline KPIs. Expected:
--     total_net_sales 3777137.75 | total_orders 56190 | avg_order_value 67.22 | gross_margin_pct 27.10
--     online 13.87 | private label 36.58 | SNAP 5.72 | loyalty 77.61 | YTD growth 2.42 | new members/month 148.0
SELECT * FROM vw_kpi_summary;

-- A3. Dimension sizes. Expected: stores 5 | products 161 | members 6001 (incl. Guest row 0) | days 638
SELECT (SELECT COUNT(*) FROM clean_stores)   AS stores,
       (SELECT COUNT(*) FROM clean_products) AS products,
       (SELECT COUNT(*) FROM dim_customer)   AS customers_incl_guest,
       (SELECT COUNT(*) FROM dim_date)       AS days;

-- A4. No orphan keys: each of these should return 0.
SELECT COUNT(*) AS fact_rows_with_no_store   FROM fact_sales_lines f LEFT JOIN clean_stores   s ON s.store_key  = f.store_key  WHERE s.store_key  IS NULL;
SELECT COUNT(*) AS fact_rows_with_no_product FROM fact_sales_lines f LEFT JOIN clean_products p ON p.product_id = f.product_id WHERE p.product_id IS NULL;
SELECT COUNT(*) AS fact_rows_with_no_customer FROM fact_sales_lines f LEFT JOIN dim_customer  c ON c.customer_id = f.customer_id WHERE c.customer_id IS NULL;
SELECT COUNT(*) AS fact_rows_with_no_date    FROM fact_sales_lines f LEFT JOIN dim_date      d ON d.`date`     = f.order_date  WHERE d.`date`     IS NULL;

-- ---------- (B) THE FIVE REQUIRED METRICS -----------------------------
-- B1. TOTAL SALES OVER TIME (monthly, with same-month-last-year and growth)
SELECT `year_month`, net_sales, net_sales_last_year, yoy_growth_pct FROM vw_monthly_sales;

-- B2. SALES BY CATEGORY (department)
SELECT * FROM vw_sales_by_department;

-- B3. SALES BY REGION (store) and by where members live
SELECT * FROM vw_sales_by_store;
SELECT * FROM vw_sales_by_customer_town;

-- B4. CUSTOMER ACQUISITION RATE
SELECT * FROM vw_customer_acquisition;

-- B5. AVERAGE ORDER VALUE (overall and by month)
SELECT * FROM vw_average_order_value_overall;
SELECT * FROM vw_aov_by_month;

-- B6. EXTENSION: customer segments (RFM)
SELECT * FROM vw_segment_summary;
