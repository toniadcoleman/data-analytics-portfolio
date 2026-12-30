/* Final Career Simulation - Healthcare Data Analysis | Tonia D. Coleman | October 2026
   Run in Fabric: Tonia_Final_lakehouse -> SQL analytics endpoint. */

/* ---------------------------------------------------------------------
   09  REPORTING VIEW - one flat, readable view for reporting / export
       (Run this block by itself. Re-running needs DROP VIEW first.)
   --------------------------------------------------------------------- */
CREATE VIEW dbo.vw_admission_report AS
SELECT
    f.encounter_id,
    f.[Date of Admission],
    f.[Discharge Date],
    f.[Length of stay],
    f.[Admission Type],
    f.[Billing Amount],
    f.[Test Results],
    p.Name, p.Age, p.[Age Group], p.Gender, p.[Blood Type],
    c.[Medical Condition], c.Medication,
    d.Doctor,
    h.Hospital,
    i.[Insurance Provider]
FROM dbo.fact_admission AS f
JOIN dbo.dim_patient    AS p ON p.patient_id   = f.patient_id
JOIN dbo.dim_clinical   AS c ON c.clinical_id  = f.clinical_id
JOIN dbo.dim_doctor     AS d ON d.doctor_id    = f.doctor_id
JOIN dbo.dim_hospital   AS h ON h.hospital_id  = f.hospital_id
JOIN dbo.dim_insurance  AS i ON i.insurance_id = f.insurance_id;

