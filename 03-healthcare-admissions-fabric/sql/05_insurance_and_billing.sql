/* Final Career Simulation - Healthcare Data Analysis | Tonia D. Coleman | October 2026
   Run in Fabric: Tonia_Final_lakehouse -> SQL analytics endpoint. */

/* ---------------------------------------------------------------------
   05  INSURANCE PROVIDERS AND BILLING
   --------------------------------------------------------------------- */

-- 5a. Billing by insurance provider
SELECT
    i.[Insurance Provider],
    COUNT(*)                                                AS admissions,
    ROUND(SUM(f.[Billing Amount]), 2)                       AS total_billed,
    ROUND(100.0 * SUM(f.[Billing Amount]) / SUM(SUM(f.[Billing Amount])) OVER (), 2)
                                                            AS pct_of_billing,
    ROUND(AVG(f.[Billing Amount]), 2)                       AS avg_billed
FROM dbo.fact_admission AS f
JOIN dbo.dim_insurance  AS i ON i.insurance_id = f.insurance_id
GROUP BY i.[Insurance Provider]
ORDER BY total_billed DESC;

-- 5b. Billing bands - how many admissions fall in each cost range
SELECT
    CASE
        WHEN [Billing Amount] < 10000 THEN '1. Under $10K'
        WHEN [Billing Amount] < 25000 THEN '2. $10K - $25K'
        WHEN [Billing Amount] < 40000 THEN '3. $25K - $40K'
        ELSE                              '4. $40K and over'
    END                                    AS billing_band,
    COUNT(*)                               AS admissions,
    ROUND(SUM([Billing Amount]), 2)        AS total_billed
FROM dbo.fact_admission
GROUP BY
    CASE
        WHEN [Billing Amount] < 10000 THEN '1. Under $10K'
        WHEN [Billing Amount] < 25000 THEN '2. $10K - $25K'
        WHEN [Billing Amount] < 40000 THEN '3. $25K - $40K'
        ELSE                              '4. $40K and over'
    END
ORDER BY billing_band;

-- 5c. Average bill by condition and insurance provider (matrix)
SELECT
    c.[Medical Condition],
    i.[Insurance Provider],
    ROUND(AVG(f.[Billing Amount]), 2) AS avg_billed
FROM dbo.fact_admission AS f
JOIN dbo.dim_clinical   AS c ON c.clinical_id  = f.clinical_id
JOIN dbo.dim_insurance  AS i ON i.insurance_id = f.insurance_id
GROUP BY c.[Medical Condition], i.[Insurance Provider]
ORDER BY c.[Medical Condition], avg_billed DESC;

