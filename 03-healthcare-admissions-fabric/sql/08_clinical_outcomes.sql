/* Final Career Simulation - Healthcare Data Analysis | Tonia D. Coleman | October 2026
   Run in Fabric: Tonia_Final_lakehouse -> SQL analytics endpoint. */

/* ---------------------------------------------------------------------
   08  CLINICAL OUTCOMES - test results
   --------------------------------------------------------------------- */

-- 8a. Test results by medical condition
SELECT
    c.[Medical Condition],
    SUM(CASE WHEN f.[Test Results] = 'Normal'       THEN 1 ELSE 0 END) AS normal,
    SUM(CASE WHEN f.[Test Results] = 'Abnormal'     THEN 1 ELSE 0 END) AS abnormal,
    SUM(CASE WHEN f.[Test Results] = 'Inconclusive' THEN 1 ELSE 0 END) AS inconclusive,
    ROUND(100.0 * SUM(CASE WHEN f.[Test Results] = 'Abnormal' THEN 1 ELSE 0 END) / COUNT(*), 2)
                                                                       AS pct_abnormal
FROM dbo.fact_admission AS f
JOIN dbo.dim_clinical   AS c ON c.clinical_id = f.clinical_id
GROUP BY c.[Medical Condition]
ORDER BY pct_abnormal DESC;

-- 8b. Does a longer stay go with different test results?
SELECT
    f.[Test Results],
    COUNT(*)                                          AS admissions,
    ROUND(AVG(CAST(f.[Length of stay] AS FLOAT)), 2)  AS avg_stay_days,
    ROUND(AVG(f.[Billing Amount]), 2)                 AS avg_billed
FROM dbo.fact_admission AS f
GROUP BY f.[Test Results]
ORDER BY admissions DESC;

