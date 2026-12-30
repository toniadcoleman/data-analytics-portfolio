/* Final Career Simulation - Healthcare Data Analysis | Tonia D. Coleman | October 2026
   Run in Fabric: Tonia_Final_lakehouse -> SQL analytics endpoint. */

/* ---------------------------------------------------------------------
   01  DATA QUALITY CHECKS  (proves the cleaning worked)
   --------------------------------------------------------------------- */

-- 1a. Row counts for every table in the star schema
SELECT 'fact_admission' AS table_name, COUNT(*) AS row_count FROM dbo.fact_admission
UNION ALL SELECT 'dim_patient',   COUNT(*) FROM dbo.dim_patient
UNION ALL SELECT 'dim_clinical',  COUNT(*) FROM dbo.dim_clinical
UNION ALL SELECT 'dim_doctor',    COUNT(*) FROM dbo.dim_doctor
UNION ALL SELECT 'dim_hospital',  COUNT(*) FROM dbo.dim_hospital
UNION ALL SELECT 'dim_insurance', COUNT(*) FROM dbo.dim_insurance
UNION ALL SELECT 'dim_date',      COUNT(*) FROM dbo.dim_date;

-- 1b. Missing values and broken keys in the fact table (all should be 0)
SELECT
    SUM(CASE WHEN [Billing Amount]    IS NULL THEN 1 ELSE 0 END) AS missing_billing,
    SUM(CASE WHEN [Date of Admission] IS NULL THEN 1 ELSE 0 END) AS missing_admit_date,
    SUM(CASE WHEN [Discharge Date]    IS NULL THEN 1 ELSE 0 END) AS missing_discharge_date,
    SUM(CASE WHEN patient_id   IS NULL THEN 1 ELSE 0 END)        AS missing_patient_key,
    SUM(CASE WHEN clinical_id  IS NULL THEN 1 ELSE 0 END)        AS missing_clinical_key,
    SUM(CASE WHEN doctor_id    IS NULL THEN 1 ELSE 0 END)        AS missing_doctor_key,
    SUM(CASE WHEN hospital_id  IS NULL THEN 1 ELSE 0 END)        AS missing_hospital_key,
    SUM(CASE WHEN insurance_id IS NULL THEN 1 ELSE 0 END)        AS missing_insurance_key
FROM dbo.fact_admission;

-- 1c. Business-rule checks (all should be 0)
SELECT
    SUM(CASE WHEN [Billing Amount] < 0 THEN 1 ELSE 0 END)                AS negative_billing,
    SUM(CASE WHEN [Discharge Date] < [Date of Admission] THEN 1 ELSE 0 END) AS discharge_before_admit,
    SUM(CASE WHEN [Length of stay] <> DATEDIFF(day, [Date of Admission], [Discharge Date])
             THEN 1 ELSE 0 END)                                          AS length_of_stay_mismatch
FROM dbo.fact_admission;

-- 1d. Remaining duplicate admissions (should return no rows)
SELECT patient_id, [Date of Admission], clinical_id, hospital_id, COUNT(*) AS copies
FROM dbo.fact_admission
GROUP BY patient_id, [Date of Admission], clinical_id, hospital_id
HAVING COUNT(*) > 1;

-- 1e. Date coverage of the data
SELECT MIN([Date of Admission]) AS first_admission,
       MAX([Date of Admission]) AS last_admission,
       MAX([Discharge Date])    AS last_discharge
FROM dbo.fact_admission;

