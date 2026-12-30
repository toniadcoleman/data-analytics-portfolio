/* Final Career Simulation - Healthcare Data Analysis | Tonia D. Coleman | October 2026
   Run in Fabric: Tonia_Final_lakehouse -> SQL analytics endpoint. */

/* ---------------------------------------------------------------------
   06  ADMISSION TYPES AND TRENDS OVER TIME
   --------------------------------------------------------------------- */

-- 6a. Admission type
SELECT
    f.[Admission Type],
    COUNT(*)                                          AS admissions,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_admissions,
    ROUND(AVG(f.[Billing Amount]), 2)                 AS avg_billed,
    ROUND(AVG(CAST(f.[Length of stay] AS FLOAT)), 2)  AS avg_stay_days
FROM dbo.fact_admission AS f
GROUP BY f.[Admission Type]
ORDER BY admissions DESC;

-- 6b. Admissions and billing by year, with year-over-year change
SELECT
    d.[Year],
    COUNT(*)                                     AS admissions,
    ROUND(SUM(f.[Billing Amount]), 2)            AS total_billed,
    LAG(COUNT(*)) OVER (ORDER BY d.[Year])       AS prior_year_admissions,
    ROUND(100.0 * (COUNT(*) - LAG(COUNT(*)) OVER (ORDER BY d.[Year]))
          / NULLIF(LAG(COUNT(*)) OVER (ORDER BY d.[Year]), 0), 2) AS yoy_change_pct
FROM dbo.fact_admission AS f
JOIN dbo.dim_date       AS d ON d.[Date] = f.[Date of Admission]
GROUP BY d.[Year]
ORDER BY d.[Year];

-- 6c. Seasonality - admissions by month of year (all years combined)
SELECT
    d.[Month Number],
    d.[Month Name],
    COUNT(*)                                AS admissions,
    ROUND(AVG(f.[Billing Amount]), 2)       AS avg_billed
FROM dbo.fact_admission AS f
JOIN dbo.dim_date       AS d ON d.[Date] = f.[Date of Admission]
GROUP BY d.[Month Number], d.[Month Name]
ORDER BY d.[Month Number];

-- 6d. Admissions by day of week
SELECT
    d.[Day of Week],
    COUNT(*) AS admissions
FROM dbo.fact_admission AS f
JOIN dbo.dim_date       AS d ON d.[Date] = f.[Date of Admission]
GROUP BY d.[Day of Week]
ORDER BY admissions DESC;

