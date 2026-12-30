// =====================================================================
// Final Career Simulation - Healthcare Data Analysis
// Power Query (M) code for Dataflow Gen2:  Dataflow_tonia_final_healthcare
// 8 queries: healthcare_clean (cleaning) + 6 dimensions + 1 fact table
// Destination for all: Lakehouse  Tonia_Final_lakehouse
// Author: Tonia D. Coleman  |  October 2026
// =====================================================================


// ---------------------------------------------------------------------
// QUERY 1: healthcare_clean   (cleaning steps, built in the editor UI)
// ---------------------------------------------------------------------
// Applied steps, in order:
//   1. Source / Navigation       - healthcare dataset (Kaggle: prasad22/healthcare-dataset)
//   2. Promoted headers          - first row becomes column names
//   3. Changed column type       - text, whole number, date, decimal types set per column
//   4. Capitalized each word     - Name  (fixes random casing such as "bOBby JaCKson")
//   5. Trimmed text              - Name  (removes leading/trailing spaces)
//   6. Capitalized each word     - Hospital
//   7. Replaced value            - Hospital: remove stray commas (e.g. "Smith, and Sons")
//   8. Calculated absolute value - Billing Amount (negative amounts were data-entry errors)
//   9. Rounded off               - Billing Amount to 2 decimal places (dollars and cents)
//  10. Added conditional column  - Age Group: < 18 Pediatric, < 64 Adult, else Senior
//  11. Subtracted days           - Length of stay = Discharge Date - Date of Admission
//  12. Removed columns           - Room Number (not needed for analysis)
//  13. Removed duplicates        - all columns (BEFORE the index, so true duplicates are removed)
//  14. Added index column        - encounter_id, starting at 0
//  15. Changed type              - Age Group to Text


// ---------------------------------------------------------------------
// QUERY 2: dim_patient
// ---------------------------------------------------------------------
let
    Source    = healthcare_clean,
    Kept      = Table.SelectColumns(Source, {"Name", "Age", "Gender", "Blood Type", "Age Group"}),
    Distinct  = Table.Distinct(Kept),
    Indexed   = Table.AddIndexColumn(Distinct, "patient_id", 0, 1, Int64.Type),
    Reordered = Table.ReorderColumns(Indexed, {"patient_id", "Name", "Age", "Gender", "Blood Type", "Age Group"})
in
    Reordered


// ---------------------------------------------------------------------
// QUERY 3: dim_clinical
// ---------------------------------------------------------------------
let
    Source    = healthcare_clean,
    Kept      = Table.SelectColumns(Source, {"Medical Condition", "Medication"}),
    Distinct  = Table.Distinct(Kept),
    Indexed   = Table.AddIndexColumn(Distinct, "clinical_id", 0, 1, Int64.Type),
    Reordered = Table.ReorderColumns(Indexed, {"clinical_id", "Medical Condition", "Medication"})
in
    Reordered


// ---------------------------------------------------------------------
// QUERY 4: dim_doctor
// ---------------------------------------------------------------------
let
    Source    = healthcare_clean,
    Kept      = Table.SelectColumns(Source, {"Doctor"}),
    Distinct  = Table.Distinct(Kept),
    Indexed   = Table.AddIndexColumn(Distinct, "doctor_id", 0, 1, Int64.Type),
    Reordered = Table.ReorderColumns(Indexed, {"doctor_id", "Doctor"})
in
    Reordered


// ---------------------------------------------------------------------
// QUERY 5: dim_hospital
// ---------------------------------------------------------------------
let
    Source    = healthcare_clean,
    Kept      = Table.SelectColumns(Source, {"Hospital"}),
    Distinct  = Table.Distinct(Kept),
    Indexed   = Table.AddIndexColumn(Distinct, "hospital_id", 0, 1, Int64.Type),
    Reordered = Table.ReorderColumns(Indexed, {"hospital_id", "Hospital"})
in
    Reordered


// ---------------------------------------------------------------------
// QUERY 6: dim_insurance
// ---------------------------------------------------------------------
let
    Source    = healthcare_clean,
    Kept      = Table.SelectColumns(Source, {"Insurance Provider"}),
    Distinct  = Table.Distinct(Kept),
    Indexed   = Table.AddIndexColumn(Distinct, "insurance_id", 0, 1, Int64.Type),
    Reordered = Table.ReorderColumns(Indexed, {"insurance_id", "Insurance Provider"})
in
    Reordered


// ---------------------------------------------------------------------
// QUERY 7: dim_date   (calendar table, 2018-01-01 to 2025-12-31)
// ---------------------------------------------------------------------
let
    StartDate     = #date(2018, 1, 1),
    EndDate       = #date(2025, 12, 31),
    DayCount      = Duration.Days(EndDate - StartDate) + 1,
    Source        = List.Dates(StartDate, DayCount, #duration(1, 0, 0, 0)),
    TableFromList = Table.FromList(Source, Splitter.SplitByNothing(), {"Date"}, null, ExtraValues.Error),
    ChangedType   = Table.TransformColumnTypes(TableFromList, {{"Date", type date}}),
    AddYear       = Table.AddColumn(ChangedType, "Year", each Date.Year([Date]), Int64.Type),
    AddQuarter    = Table.AddColumn(AddYear, "Quarter", each "Q" & Text.From(Date.QuarterOfYear([Date])), type text),
    AddMonthNum   = Table.AddColumn(AddQuarter, "Month Number", each Date.Month([Date]), Int64.Type),
    AddMonthName  = Table.AddColumn(AddMonthNum, "Month Name", each Date.MonthName([Date]), type text),
    AddDayOfWeek  = Table.AddColumn(AddMonthName, "Day of Week", each Date.DayOfWeekName([Date]), type text),
    AddMonthStart = Table.AddColumn(AddDayOfWeek, "Month Start", each Date.StartOfMonth([Date]), type date)   // for the Power BI forecast
in
    AddMonthStart


// ---------------------------------------------------------------------
// QUERY 8: fact_admission   (one row per hospital admission)
// ---------------------------------------------------------------------
let
    Source = healthcare_clean,
    M1 = Table.NestedJoin(Source, {"Medical Condition", "Medication"}, dim_clinical, {"Medical Condition", "Medication"}, "dim_clinical", JoinKind.LeftOuter),
    M2 = Table.NestedJoin(M1, {"Doctor"}, dim_doctor, {"Doctor"}, "dim_doctor", JoinKind.LeftOuter),
    M3 = Table.NestedJoin(M2, {"Hospital"}, dim_hospital, {"Hospital"}, "dim_hospital", JoinKind.LeftOuter),
    M4 = Table.NestedJoin(M3, {"Insurance Provider"}, dim_insurance, {"Insurance Provider"}, "dim_insurance", JoinKind.LeftOuter),
    M5 = Table.NestedJoin(M4, {"Name", "Age", "Gender", "Blood Type", "Age Group"}, dim_patient, {"Name", "Age", "Gender", "Blood Type", "Age Group"}, "dim_patient", JoinKind.LeftOuter),
    E1 = Table.ExpandTableColumn(M5, "dim_clinical",  {"clinical_id"},  {"clinical_id"}),
    E2 = Table.ExpandTableColumn(E1, "dim_doctor",    {"doctor_id"},    {"doctor_id"}),
    E3 = Table.ExpandTableColumn(E2, "dim_hospital",  {"hospital_id"},  {"hospital_id"}),
    E4 = Table.ExpandTableColumn(E3, "dim_insurance", {"insurance_id"}, {"insurance_id"}),
    E5 = Table.ExpandTableColumn(E4, "dim_patient",   {"patient_id"},   {"patient_id"}),
    RemovedText = Table.RemoveColumns(E5, {"Name", "Age", "Gender", "Blood Type", "Age Group", "Medical Condition", "Medication", "Doctor", "Hospital", "Insurance Provider"})
in
    RemovedText

