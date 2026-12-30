/* Final Career Simulation - Healthcare Data Analysis | Tonia D. Coleman | October 2026
   Run in Fabric: Tonia_Final_lakehouse -> SQL analytics endpoint. */

/* ---------------------------------------------------------------------
   04  PATIENT DEMOGRAPHICS
   --------------------------------------------------------------------- */

-- 4a. Age group
SELECT
    p.[Age Group],
    COUNT(*)                                          AS admissions,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_admissions,
    ROUND(AVG(f.[Billing Amount]), 2)                 AS avg_billed,
    ROUND(AVG(CAST(f.[Length of stay] AS FLOAT)), 2)  AS avg_stay_days
FROM dbo.fact_admission AS f
JOIN dbo.dim_patient    AS p ON p.patient_id = f.patient_id
GROUP BY p.[Age Group]
ORDER BY admissions DESC;

-- 4b. Gender
SELECT
    p.Gender,
    COUNT(*)                                          AS admissions,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_admissions,
    ROUND(AVG(f.[Billing Amount]), 2)                 AS avg_billed
FROM dbo.fact_admission AS f
JOIN dbo.dim_patient    AS p ON p.patient_id = f.patient_id
GROUP BY p.Gender;

-- 4c. Most common condition within each age group
WITH ranked AS (
    SELECT p.[Age Group], c.[Medical Condition], COUNT(*) AS admissions,
           RANK() OVER (PARTITION BY p.[Age Group] ORDER BY COUNT(*) DESC) AS rnk
    FROM dbo.fact_admission AS f
    JOIN dbo.dim_patient    AS p ON p.patient_id  = f.patient_id
    JOIN dbo.dim_clinical   AS c ON c.clinical_id = f.clinical_id
    GROUP BY p.[Age Group], c.[Medical Condition]
)
SELECT [Age Group], [Medical Condition], admissions
FROM ranked
WHERE rnk = 1
ORDER BY [Age Group];

-- 4d. Blood type distribution
SELECT p.[Blood Type], COUNT(*) AS admissions
FROM dbo.fact_admission AS f
JOIN dbo.dim_patient    AS p ON p.patient_id = f.patient_id
GROUP BY p.[Blood Type]
ORDER BY admissions DESC;

