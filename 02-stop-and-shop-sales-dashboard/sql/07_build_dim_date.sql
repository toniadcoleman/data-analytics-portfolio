-- =============================================================================
-- 07_build_dim_date.sql   (MySQL 8.0)
-- WHAT: a CALENDAR (date dimension) with one row per day, from the first to the
--       last date in the fact table, plus year / quarter / month / weekday /
--       weekend flag / holiday name.
-- WHY a calendar table instead of extracting the month from each sale:
--  * Every "over time" question (month-over-month, YoY, weekday vs weekend,
--    holiday spikes) needs the SAME definition of "which month/quarter is this".
--    Build it once, reuse it everywhere (and it is what Power BI's time
--    intelligence DAX functions expect).
--  * It contains EVERY day, even days with no sales - so a line chart shows a
--    true $0 instead of silently connecting two distant points.
-- WHY a RECURSIVE CTE: SQLite has no built-in "generate a date range"
--    function, so we start at the first date and keep adding one day until we
--    reach the last. This is standard, portable SQL (also works in SQL Server,
--    PostgreSQL, Snowflake) - a common interview topic.
-- Holiday names are real calendar events (Easter, Memorial Day, Thanksgiving...)
-- so the dashboard can annotate sales spikes.
-- =============================================================================
USE stopshop_baldwin;
-- MySQL stops a recursive CTE after 1000 rounds by default; we need 638 (one per day),
-- so this is safe, but we raise the limit anyway so extending the date range never breaks.
SET SESSION cte_max_recursion_depth = 10000;
DROP TABLE IF EXISTS dim_date;
CREATE TABLE dim_date AS
WITH RECURSIVE bounds AS (
    SELECT MIN(order_date) AS d0, MAX(order_date) AS d1 FROM fact_sales_lines
),
dates(d) AS (
    SELECT d0 FROM bounds
    UNION ALL
    SELECT DATE_ADD(d, INTERVAL 1 DAY) FROM dates, bounds WHERE d < bounds.d1
)
SELECT
    d                                                         AS `date`,
    YEAR(d)                                                   AS `year`,
    MONTH(d)                                                  AS month_num,
    MONTHNAME(d)                                              AS month_name,
    DATE_FORMAT(d, '%Y-%m')                                   AS `year_month`,
    DATE_SUB(d, INTERVAL DAYOFMONTH(d) - 1 DAY)               AS month_start,
    CONCAT('Q', QUARTER(d))                                   AS `quarter`,
    CONCAT(YEAR(d), ' Q', QUARTER(d))                         AS year_quarter,
    -- Monday of the week this date falls in (WEEKDAY(): Monday = 0 ... Sunday = 6)
    DATE_SUB(d, INTERVAL WEEKDAY(d) DAY)                      AS week_start,
    DAYNAME(d)                                                AS day_of_week,
    WEEKDAY(d) + 1                                            AS day_of_week_num,   -- Monday = 1 ... Sunday = 7
    CASE WHEN WEEKDAY(d) IN (5, 6) THEN 1 ELSE 0 END          AS is_weekend,
    CASE d
        WHEN '2025-02-09' THEN 'Super Bowl Sunday'     WHEN '2026-02-08' THEN 'Super Bowl Sunday'
        WHEN '2025-04-19' THEN 'Easter weekend'        WHEN '2026-04-04' THEN 'Easter weekend'
        WHEN '2025-05-24' THEN 'Memorial Day weekend'  WHEN '2025-05-25' THEN 'Memorial Day weekend'
        WHEN '2026-05-23' THEN 'Memorial Day weekend'  WHEN '2026-05-24' THEN 'Memorial Day weekend'
        WHEN '2025-07-03' THEN 'July 4th eve'          WHEN '2026-07-03' THEN 'July 4th eve'
        WHEN '2025-08-30' THEN 'Labor Day weekend'     WHEN '2026-09-05' THEN 'Labor Day weekend'
        WHEN '2025-11-25' THEN 'Thanksgiving week'     WHEN '2025-11-26' THEN 'Thanksgiving Eve'
        WHEN '2025-11-27' THEN 'Thanksgiving Day'
        WHEN '2025-12-23' THEN 'Christmas run-up'      WHEN '2025-12-24' THEN 'Christmas Eve'
        WHEN '2025-12-25' THEN 'Christmas Day'         WHEN '2025-12-31' THEN 'New Year''s Eve'
        ELSE NULL END                                         AS holiday_name
FROM dates;
CREATE UNIQUE INDEX idx_dim_date ON dim_date(`date`);
