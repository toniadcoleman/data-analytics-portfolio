/* Final Career Simulation - Healthcare Data Analysis | Tonia D. Coleman | October 2026
   Run in Fabric: Tonia_Final_lakehouse -> SQL analytics endpoint. */

/* ---------------------------------------------------------------------
   02  HEADLINE KPIs  (these match the dashboard KPI cards)
   --------------------------------------------------------------------- */
SELECT
    COUNT(*)                                                    AS total_admissions,
    COUNT(DISTINCT f.patient_id)                                AS unique_patients,
    ROUND(SUM(f.[Billing Amount]), 2)                           AS total_billed,
    ROUND(AVG(f.[Billing Amount]), 2)                           AS avg_billed_per_admission,
    ROUND(MAX(f.[Billing Amount]), 2)                           AS max_billed,
    ROUND(AVG(CAST(f.[Length of stay] AS FLOAT)), 2)            AS avg_length_of_stay_days,
    ROUND(AVG(CAST(p.Age AS FLOAT)), 1)                         AS avg_patient_age,
    ROUND(100.0 * SUM(CASE WHEN f.[Admission Type] = 'Emergency' THEN 1 ELSE 0 END) / COUNT(*), 2)
                                                                AS emergency_admission_pct,
    ROUND(100.0 * SUM(CASE WHEN f.[Test Results] = 'Abnormal' THEN 1 ELSE 0 END) / COUNT(*), 2)
                                                                AS abnormal_test_pct
FROM dbo.fact_admission AS f
JOIN dbo.dim_patient    AS p ON p.patient_id = f.patient_id;

