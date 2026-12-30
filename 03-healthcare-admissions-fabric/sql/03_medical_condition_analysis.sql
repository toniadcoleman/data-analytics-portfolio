/* Final Career Simulation - Healthcare Data Analysis | Tonia D. Coleman | October 2026
   Run in Fabric: Tonia_Final_lakehouse -> SQL analytics endpoint. */

/* ---------------------------------------------------------------------
   03  MEDICAL CONDITIONS  - volume, cost, and length of stay
   --------------------------------------------------------------------- */

-- 3a. Condition summary with share of all admissions
SELECT
    c.[Medical Condition],
    COUNT(*)                                                       AS admissions,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)             AS pct_of_admissions,
    ROUND(SUM(f.[Billing Amount]), 2)                              AS total_billed,
    ROUND(AVG(f.[Billing Amount]), 2)                              AS avg_billed,
    ROUND(AVG(CAST(f.[Length of stay] AS FLOAT)), 2)               AS avg_stay_days,
    RANK() OVER (ORDER BY AVG(f.[Billing Amount]) DESC)            AS cost_rank
FROM dbo.fact_admission AS f
JOIN dbo.dim_clinical   AS c ON c.clinical_id = f.clinical_id
GROUP BY c.[Medical Condition]
ORDER BY admissions DESC;

-- 3b. Most prescribed medication for each condition
WITH med AS (
    SELECT c.[Medical Condition], c.Medication, COUNT(*) AS prescriptions,
           RANK() OVER (PARTITION BY c.[Medical Condition] ORDER BY COUNT(*) DESC) AS rnk
    FROM dbo.fact_admission AS f
    JOIN dbo.dim_clinical   AS c ON c.clinical_id = f.clinical_id
    GROUP BY c.[Medical Condition], c.Medication
)
SELECT [Medical Condition], Medication, prescriptions
FROM med
WHERE rnk = 1
ORDER BY [Medical Condition];

