# Tonia D. Coleman: Data Analytics Portfolio

Data analyst with an audit and compliance background in finance and healthcare. I completed Hofstra University's **Data Analytics and Visualization Boot Camp** (November 2026), where I built the projects below using **Excel, SQL (MySQL and T-SQL), Python (pandas), Power BI, DAX and Microsoft Fabric**.

Each project folder includes the full written report as a PDF.

I approach data the way I approached audits: scope the population, test data integrity, document every exception, quantify the findings, and give leaders clear recommendations.

## Projects

### [2012 Workplace Fatalities: Exploratory Data Analysis](01-workplace-fatalities-eda/)
**Excel** — AFL-CIO worker-safety data for all 50 states
* Cleaned and verified the data (reconciled to the published national total within 0.2%) and documented every change in a cleaning log.
* Tested whether program type, inspection frequency or fines relate to fatality rates using descriptive statistics, a box plot, correlation and a trend line, then built an interactive PivotTable dashboard with four slicers.
* Key finding: none of them do (R² = 0.015 for inspection frequency); the most dangerous states share energy, mining, agriculture and fishing economies.


### [Sales Performance & Product Trend Analysis Dashboard](02-stop-and-shop-sales-dashboard/)
**MySQL · Python · Power BI · DAX** — Stop & Shop, Baldwin, NY and four neighboring stores (simulated transactions, real store locations and benchmarks)
* Cleaned 385,064 messy receipt lines (three date formats, duplicates, discounts stored three ways, orphan products) into a star schema, keeping 381,750 rows (99.14%) with every exclusion counted.
* Wrote 44 DAX measures and built a three-page interactive dashboard: sales trend, departments, stores and regions, customer acquisition, average order value, RFM segments, targets and a forecast.
* Key finding: private-label products earn a 32.5% margin vs 24.0% for national brands, the main profit lever.

![Executive Overview](02-stop-and-shop-sales-dashboard/images/page1-executive-overview.png)

### [Healthcare Admissions Analysis](03-healthcare-admissions-fabric/)
**Microsoft Fabric · Power Query (M) · T-SQL · DAX · Power BI** — public synthetic Kaggle dataset, 55,500 admissions
* Cleaned 55,500 records in Fabric Dataflow Gen2 (removing 534 duplicates), modeled a star schema (1 fact, 6 dimensions), validated and analyzed it with ten T-SQL scripts, and built a four-page interactive Power BI dashboard with a 12-month forecast.
* Key findings: one in three admissions is an emergency; billing does not rise with length of stay (r = −0.005), a likely charge-capture issue; 408 very low and 454 very high bills flagged for audit.

![Financial and Executive Summary](03-healthcare-admissions-fabric/screenshots/01_financial_executive_summary.png)

## Contact

Baldwin, NY · Open to remote Data Analyst, Compliance Analyst, Audit and GRC roles · [LinkedIn](https://www.linkedin.com/in/tonia-d-coleman-7a033898/)
