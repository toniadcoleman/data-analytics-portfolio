# Healthcare Admissions Analytics – Microsoft Fabric, SQL & Power BI

**Tonia D. Coleman** · Hofstra University Data Analytics & Visualization Boot Camp · Final Career Simulation (October 2026)

I took 55,500 raw hospital admission records and turned them into a validated star-schema model, ten SQL analyses, and a four-page interactive Power BI dashboard with a 12-month forecast. The goal: give hospital leaders clear answers about volume, cost, patients, capacity and what to expect next year.

![Financial and Executive Summary](screenshots/01_financial_executive_summary.png)

---

## Written reports

* [Full project report (PDF, 14 pages)](Healthcare_Full_Project_Report.pdf): summary, methodology, findings, recommendations, challenges and next steps
* [Portfolio case study (PDF, 4 pages)](Healthcare_Case_Study.pdf)

## The business questions
- How many patients are we admitting, and is volume rising or falling?
- Which conditions drive the most admissions and billing?
- Who are our patients (age group, gender, blood type)?
- How long do patients stay, and how many admissions are emergencies?
- Which insurers carry the most billing, and where are the high-cost cases?
- What should we plan for over the next 12 months?

## Headline results
| Metric | Result |
|---|---|
| Admissions (after cleaning) | **54,966** (534 duplicates removed from 55,500) |
| Total billed | **$1.40 billion** ($1,404,174,862.05) |
| Average bill per admission | **$25,546.24** |
| Average length of stay | **15.5 days** |
| Emergency admissions | **32.93%** |
| Abnormal test results | **33.54%** |
| 12-month forecast | **≈ 11,000 admissions, $280.9M** billed |

## Tools
| Tool | Used for |
|---|---|
| Microsoft Fabric Dataflow Gen2 (Power Query) | Cleaning, transformation, star schema |
| Fabric Lakehouse + SQL analytics endpoint (T-SQL) | Storage, validation and analysis |
| Semantic model (Direct Lake) + DAX | Relationships and reusable measures |
| Power BI | Four-page interactive dashboard and forecast |

## How I built it
1. **Cleaned the data** in Power Query – fixed random capitalization in names, removed stray commas, corrected negative bills, rounded billing, added *Age Group* and *Length of stay*, and removed **534 exact duplicates** *before* adding a unique ID (adding the ID first makes every row unique, so nothing gets removed).
2. **Modeled a star schema** – one fact table (`fact_admission`) and six dimensions (patient, clinical, doctor, hospital, insurance, date) with **7 one-to-many relationships**, including an inactive discharge-date relationship used through `USERELATIONSHIP`.
3. **Validated and analysed with SQL** – ten scripts: data-quality checks, KPIs, conditions, demographics, insurance and billing bands, trends, providers, clinical outcomes, a reporting view, and outlier tests plus a seasonal forecast.
4. **Wrote DAX measures** – `CALCULATE`, `DIVIDE`, `TOTALYTD`, `USERELATIONSHIP` and more.
5. **Designed the dashboard** – four aligned pages with a button slicer, drill-down, cross-filtering, an average benchmark line and a forecast with a 95% confidence band.

![Star schema](screenshots/08_star_schema.png)

## Dashboard
| Page | What it shows |
|---|---|
| Financial & Executive Summary | KPI cards, billing by year, billing by insurer, decomposition tree drill-down |
| Patient Analysis | Condition × gender matrix, admissions by quarter, test results by medication, blood type × gender |
| Operational Capacity & Efficiency | Length of stay, emergency %, stay vs. bill by condition, stay by hospital, admission mix |
| Forecast | Monthly admissions with a 12-month forecast and 95% confidence band |

![Patient Analysis](screenshots/02_patient_analysis.png)
![Operational Capacity](screenshots/03_operational_capacity.png)
![Forecast](screenshots/04_forecast.png)

**Interactivity:** slicer filtering (Obesity selected) · decomposition-tree drill-down · cross-filtering (Cancer selected)

![Slicer filter](screenshots/05_slicer_filter.png)
![Drill-down](screenshots/06_drilldown.png)

## Key insights
- **One in three admissions is an emergency** (32.93%), and two-thirds are unplanned (Emergency + Urgent).
- **Long stays are common** – average 15.5 days; 29.8% of patients stay 22+ days.
- **Billing does not rise with length of stay** (r = −0.005) – a likely charge-capture / data-quality issue.
- **Summer is the busiest season** – June–August carry 25.8% of admissions; August peaks.
- **A fifth of admissions carry over a third of billing** – bills of $40K+ are 20.6% of cases but 36.3% of dollars.
- **No statistical outliers** (IQR and 3-SD tests), but business rules flagged **408 bills under $1,000** and **454 over $50,000** for audit.

## Recommendations (selected)
1. Start discharge planning on **day 14**.
2. Add **summer capacity** (≈950 admissions/month in Jul–Aug vs ≈840 in Feb).
3. **Audit extreme bills** and link charges to length of stay.
4. Create a **master list of hospitals and doctors** with IDs (the raw data had ~40,000 free-text names).
5. Protect privacy by design – no patient names on any dashboard.

## Repository contents
```
sql/          10 T-SQL scripts (01–10)
dax/          DAX measures
powerquery/   Power Query (M) code for the 8 dataflow queries
powerbi/      Power BI report (.pbix, live connection to the Fabric model)
screenshots/  Dashboard pages, interactivity, star schema, SQL results
Healthcare_Full_Project_Report.pdf   Full written report (14 pages)
Healthcare_Case_Study.pdf            Portfolio case study (4 pages)
```

> **Note on the .pbix:** the semantic model uses Fabric Direct Lake, so the .pbix is a live-connection file – it contains the report design and connects to the model in Fabric; the screenshots show the finished dashboard.

## Data
[Kaggle Healthcare Dataset (prasad22)](https://www.kaggle.com/datasets/prasad22/healthcare-dataset) – a **synthetic** dataset; no real patients. The raw data is not redistributed here; download it from Kaggle.

## Contact
Tonia D. Coleman · [LinkedIn](https://www.linkedin.com/in/tonia-d-coleman-7a033898/)
