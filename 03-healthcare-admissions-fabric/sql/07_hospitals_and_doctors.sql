/* Final Career Simulation - Healthcare Data Analysis | Tonia D. Coleman | October 2026
   Run in Fabric: Tonia_Final_lakehouse -> SQL analytics endpoint. */

/* ---------------------------------------------------------------------
   07  HOSPITALS AND DOCTORS
   --------------------------------------------------------------------- */

-- 7a. Top 10 hospitals by total billing
SELECT TOP 10
    h.Hospital,
    COUNT(*)                          AS admissions,
    ROUND(SUM(f.[Billing Amount]), 2) AS total_billed,
    ROUND(AVG(f.[Billing Amount]), 2) AS avg_billed
FROM dbo.fact_admission AS f
JOIN dbo.dim_hospital   AS h ON h.hospital_id = f.hospital_id
GROUP BY h.Hospital
ORDER BY total_billed DESC;

-- 7b. Top 10 doctors by number of admissions
SELECT TOP 10
    d.Doctor,
    COUNT(*)                                          AS admissions,
    ROUND(AVG(CAST(f.[Length of stay] AS FLOAT)), 2)  AS avg_stay_days
FROM dbo.fact_admission AS f
JOIN dbo.dim_doctor     AS d ON d.doctor_id = f.doctor_id
GROUP BY d.Doctor
ORDER BY admissions DESC;

-- 7c. How concentrated is the workload? (hospitals by number of admissions)
SELECT admissions_per_hospital, COUNT(*) AS hospitals
FROM (
    SELECT hospital_id, COUNT(*) AS admissions_per_hospital
    FROM dbo.fact_admission
    GROUP BY hospital_id
) AS x
GROUP BY admissions_per_hospital
ORDER BY admissions_per_hospital;

