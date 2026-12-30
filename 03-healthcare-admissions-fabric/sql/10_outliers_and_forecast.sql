/* Final Career Simulation - Healthcare Data Analysis | Tonia D. Coleman | October 2026
   Run in Fabric: Tonia_Final_lakehouse -> SQL analytics endpoint. */

/* ---------------------------------------------------------------------
   10  OUTLIERS AND FORECAST
   --------------------------------------------------------------------- */

-- 10a. Billing distribution: quartiles, IQR fences, mean and standard deviation
WITH stats AS (
    SELECT TOP 1
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY [Billing Amount]) OVER () AS q1,
        PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY [Billing Amount]) OVER () AS median_bill,
        PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY [Billing Amount]) OVER () AS q3,
        AVG([Billing Amount])   OVER () AS mean_bill,
        STDEV([Billing Amount]) OVER () AS sd_bill
    FROM dbo.fact_admission
)
SELECT
    ROUND(q1, 2)                       AS q1,
    ROUND(median_bill, 2)              AS median_bill,
    ROUND(q3, 2)                       AS q3,
    ROUND(q3 - q1, 2)                  AS iqr,
    ROUND(q1 - 1.5 * (q3 - q1), 2)     AS lower_fence,
    ROUND(q3 + 1.5 * (q3 - q1), 2)     AS upper_fence,
    ROUND(mean_bill, 2)                AS mean_bill,
    ROUND(sd_bill, 2)                  AS sd_bill
FROM stats;

-- 10b. Outlier counts: IQR rule, z-score > 3, and business-rule thresholds
WITH stats AS (
    SELECT TOP 1
        PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY [Billing Amount]) OVER () AS q1,
        PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY [Billing Amount]) OVER () AS q3,
        AVG([Billing Amount])   OVER () AS mean_bill,
        STDEV([Billing Amount]) OVER () AS sd_bill
    FROM dbo.fact_admission
)
SELECT
    SUM(CASE WHEN f.[Billing Amount] < s.q1 - 1.5 * (s.q3 - s.q1)
               OR f.[Billing Amount] > s.q3 + 1.5 * (s.q3 - s.q1) THEN 1 ELSE 0 END) AS iqr_outliers,
    SUM(CASE WHEN ABS(f.[Billing Amount] - s.mean_bill) > 3 * s.sd_bill THEN 1 ELSE 0 END) AS z_score_outliers,
    SUM(CASE WHEN f.[Billing Amount] < 100    THEN 1 ELSE 0 END)                          AS bills_under_100,
    SUM(CASE WHEN f.[Billing Amount] < 1000   THEN 1 ELSE 0 END)                          AS bills_under_1000,
    SUM(CASE WHEN f.[Billing Amount] > 50000  THEN 1 ELSE 0 END)                          AS bills_over_50000,
    SUM(CASE WHEN f.[Length of stay] = 30     THEN 1 ELSE 0 END)                          AS stays_of_30_days
FROM dbo.fact_admission AS f
CROSS JOIN stats AS s;

-- 10c. The five lowest and five highest bills, for audit
SELECT * FROM (
    SELECT TOP 5 'Lowest' AS which, f.encounter_id, c.[Medical Condition], f.[Admission Type],
           f.[Length of stay], f.[Billing Amount]
    FROM dbo.fact_admission AS f
    JOIN dbo.dim_clinical   AS c ON c.clinical_id = f.clinical_id
    ORDER BY f.[Billing Amount] ASC
) AS lo
UNION ALL
SELECT * FROM (
    SELECT TOP 5 'Highest' AS which, f.encounter_id, c.[Medical Condition], f.[Admission Type],
           f.[Length of stay], f.[Billing Amount]
    FROM dbo.fact_admission AS f
    JOIN dbo.dim_clinical   AS c ON c.clinical_id = f.clinical_id
    ORDER BY f.[Billing Amount] DESC
) AS hi;

-- 10d. Does a longer stay cost more? (correlation between billing and length of stay)
SELECT
    ROUND( (AVG([Billing Amount] * [Length of stay])
            - AVG([Billing Amount]) * AVG(CAST([Length of stay] AS FLOAT)))
           / (STDEVP([Billing Amount]) * STDEVP([Length of stay])), 4) AS pearson_r_billing_vs_stay
FROM dbo.fact_admission;

-- 10e. Monthly admissions and billing (the time series used for the forecast)
SELECT
    d.[Year],
    d.[Month Number],
    d.[Month Name],
    COUNT(*)                          AS admissions,
    ROUND(SUM(f.[Billing Amount]), 2) AS total_billed
FROM dbo.fact_admission AS f
JOIN dbo.dim_date       AS d ON d.[Date] = f.[Date of Admission]
GROUP BY d.[Year], d.[Month Number], d.[Month Name]
ORDER BY d.[Year], d.[Month Number];

-- 10f. Seasonal-average forecast for the next 12 months (May 2024 - Apr 2025)
--      Method: for each calendar month, average the admissions and billing of that
--      month across the full history (each month appears in 5 different years).
WITH monthly AS (
    SELECT d.[Year], d.[Month Number], d.[Month Name],
           COUNT(*) AS admissions, SUM(f.[Billing Amount]) AS billed
    FROM dbo.fact_admission AS f
    JOIN dbo.dim_date       AS d ON d.[Date] = f.[Date of Admission]
    WHERE f.[Date of Admission] >= '2019-06-01' AND f.[Date of Admission] < '2024-05-01'  -- complete months only
    GROUP BY d.[Year], d.[Month Number], d.[Month Name]
)
SELECT
    [Month Number],
    [Month Name],
    COUNT(*)                         AS years_of_history,
    ROUND(AVG(CAST(admissions AS FLOAT)), 0) AS forecast_admissions,
    ROUND(MIN(admissions), 0)        AS low_year,
    ROUND(MAX(admissions), 0)        AS high_year,
    ROUND(AVG(billed), 2)            AS forecast_billed
FROM monthly
GROUP BY [Month Number], [Month Name]
ORDER BY CASE WHEN [Month Number] >= 5 THEN [Month Number] - 5 ELSE [Month Number] + 7 END;  -- May first
