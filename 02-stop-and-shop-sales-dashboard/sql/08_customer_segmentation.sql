-- =============================================================================
-- 08_customer_segmentation.sql (MySQL 8.0)      (PROJECT EXTENSION: customer segmentation)
-- WHAT: scores every loyalty member with RFM analysis and builds dim_customer.
-- RFM = three behaviours that predict customer value:
--     R ecency  - how many days since the member's last trip (lower = better)
--     F requency - how many trips they made
--     M onetary - how much they spent in total
-- Each is scored 1-5 with NTILE(5), a window function that cuts the customers
-- into 5 equal-sized buckets. (Caveat worth knowing: when many customers tie
-- on a value, NTILE splits the ties arbitrarily; we break ties with
-- customer_id so results are repeatable.)
-- The three scores are combined with plain business rules into named segments
-- that a store manager can act on.
-- "Analysis date" is fixed at 2026-09-30 (last day of data) so the results are
-- reproducible instead of changing every day the script is run.
-- dim_customer also receives the 'Guest / Non-member' row (key 0) - the
-- "unknown member" row that guest receipts point to.
-- =============================================================================
USE stopshop_baldwin;
DROP TABLE IF EXISTS dim_customer;
CREATE TABLE dim_customer AS
WITH base AS (
    SELECT customer_id,
           MAX(order_date)           AS last_order_date,
           COUNT(DISTINCT order_id)  AS trips,
           ROUND(SUM(net_sales), 2)  AS total_spend
    FROM fact_sales_lines
    WHERE customer_id <> 0
    GROUP BY customer_id
),
r1 AS (
    SELECT *, DATEDIFF('2026-09-30', last_order_date) AS recency_days FROM base
),
scored AS (
    SELECT *,
        NTILE(5) OVER (ORDER BY recency_days DESC, customer_id) AS r_score,   -- 5 = most recent
        NTILE(5) OVER (ORDER BY trips,        customer_id)      AS f_score,   -- 5 = most trips
        NTILE(5) OVER (ORDER BY total_spend,  customer_id)      AS m_score    -- 5 = highest spend
    FROM r1
)
SELECT
    c.customer_id,
    c.home_town,
    c.household_size,
    c.signup_date,
    c.signup_month,
    s.trips, s.total_spend, s.last_order_date, s.recency_days,
    s.r_score, s.f_score, s.m_score,
    CASE
        WHEN s.customer_id IS NULL                   THEN 'No Purchases Yet'
        WHEN s.r_score >= 4 AND s.f_score >= 4       THEN 'Champions'
        WHEN s.r_score >= 3 AND s.f_score >= 3       THEN 'Loyal'
        WHEN s.r_score >= 4 AND s.f_score <= 2       THEN 'New / Promising'
        WHEN s.r_score <= 2 AND s.f_score >= 3       THEN 'At Risk'
        WHEN s.r_score <= 2 AND s.f_score <= 2       THEN 'Hibernating'
        ELSE 'Needs Attention' END                   AS segment
FROM clean_customers c
LEFT JOIN scored s ON c.customer_id = s.customer_id
UNION ALL
SELECT 0, 'Guest / Non-member', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'Guest / Non-member';
CREATE UNIQUE INDEX idx_dim_customer ON dim_customer(customer_id);
