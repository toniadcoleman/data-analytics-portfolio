# Sales Performance & Product Trend Analysis Dashboard
### Stop & Shop (Ahold Delhoize USA): Baldwin, NY Store #2577 and four neighboring stores

Career Simulation #2, Hofstra Data Analytics & Visualization Boot Camp.
Author: Tonia D. Coleman. October 2026.

> **Data provenance, stated up front.** Stop & Shop does not publish store-level or
> transaction-level sales data. The project brief allows generating your own data, so I did:
> * **Real:** store numbers, addresses and coordinates; every market benchmark (each with a source URL).
> * **Simulated:** every customer, order and order-line record (seeded Python generator, seed `20261010`;
>   I scaled volumes down and calibrated the behavior to the public benchmarks.
> * **No dollar figure in this project is Stop & Shop's actual sales.** The project demonstrates
>   my method and skills.

## The problem

A supermarket's data arrives from separate systems (store master, product catalog, loyalty
members, receipt headers, receipt lines) in inconsistent formats with duplicates, blanks and
errors. Leadership cannot decide anything from that. I turned the five messy exports into
one trustworthy star schema and a Power BI dashboard that answers:

1. How are **total sales** trending over time?
2. Which **product categories** (departments) perform best?
3. Which **regions** (stores and the towns members live in) perform best?
4. How fast is the loyalty base growing (**customer acquisition rate**)?
5. What is the **average order value**?

Extension questions I also answered: what drives profit (margin, private label, online, SNAP
exposure, day-part, RFM customer segments), plus a 30-day forecast.

## Written reports

* [Full project report (PDF, 11 pages)](Sales_Dashboard_Full_Project_Report.pdf)
* [Portfolio case study (PDF, 3 pages)](Sales_Dashboard_Case_Study.pdf)

## Dashboard

**Page 1: Executive Overview**
![Executive Overview](images/page1-executive-overview.png)

**Page 2: Store & Region**
![Store and Region](images/page2-store-and-region.png)

**Page 3: Customers, Targets & Forecast**
![Customers, Targets and Forecast](images/page3-customers-targets-forecast.png)

## What's in this folder

| Path | Contents |
|---|---|
| `sql/00_create_schema_and_load.sql` | Creates database `stopshop_baldwin`; lands raw CSVs as text (`LOAD DATA`) |
| `sql/01-05_clean_*.sql` | Clean stores, products, customers, orders, order items |
| `sql/06_build_fact_table.sql` | Joins to `fact_sales_lines`; builds `data_quality_summary` |
| `sql/07_build_dim_date.sql` | Calendar via recursive CTE, with holidays |
| `sql/08_customer_segmentation.sql` | RFM with `NTILE(5)`; guest "unknown member" row |
| `sql/09_aggregations.sql` | 15 KPI views (the 5 required metrics + extras) |
| `sql/11_verify_results.sql` | Self-checks with expected values + the five metric queries |
| `sql/run_pipeline.py`, `sql/10_export_for_powerbi.py` | Optional Python runner / CSV exporter |
| `powerbi/dax_measures.dax` | All 44 DAX measures |
| `powerbi/StopShop_Theme.json` | Custom Power BI report theme |
| `images/` | Dashboard screenshots and the star schema diagram |
| `Sales_Dashboard_Full_Project_Report.pdf` | The full 11-page written project report: summary, methodology, predicted vs achieved targets |
| `Sales_Dashboard_Case_Study.pdf` | A 3-page portfolio case study |

## Data model (star schema)

`fact_sales_lines` (grain: one product line on one receipt, 381,750 rows) is related one-to-many to
`dim_store` (5), `dim_product` (161), `dim_customer` (6,001 including the Guest row ID 0) and
`dim_date` (638 days). A second, inactive relationship links `dim_customer[signup_date]` to
`dim_date[date]` (role-playing dimension, activated with `USERELATIONSHIP`).

![Star schema](images/star-schema.png)

## Data quality: issues I found and how I resolved each

| Issue | Rows | Resolution |
|---|---:|---|
| 3 date formats and 3 time formats (plus invalid "99:99") | all dates; 100 bad times | `REGEXP` + `STR_TO_DATE` + `CASE` to a real DATE / TIME; bad time to NULL, order kept (daypart "Unknown") |
| Messy labels (channel, payment type, department, town) | throughout | `TRIM`/`UPPER` + `CASE` mapping to canonical lists |
| Duplicate customers | 120 | `ROW_NUMBER()`, keep first |
| Duplicate product rows (price updates) | 8 | Keep latest by parsed date |
| Duplicate order headers | 449 | `ROW_NUMBER()` |
| Blank customer ID, i.e. guest shopper (**valid** null) | 12,501 orders | Kept; `customer_id = 0` unknown member; `is_guest_order` flag |
| Discounts as `0.75`, `$0.75`, `15%` | 25,381 percent / 344,726 dollars / 14,957 blank | Parsed to dollars; blank = $0 |
| Negative unit price | 766 | `ABS()`, flagged |
| Zero quantity (entry error) | 1,146 | Excluded, counted |
| Quantity outlier (> 50 units) | 214 | Excluded, counted |
| Returns (negative quantity, **valid**) | 3,024 | Kept; nets against sales |
| Orphan ProductID 99999 | 1,962 | Excluded via `INNER JOIN`, counted |

**Net result:** 385,064 raw lines became **381,750** analysis-ready rows (99.14% retained). Every
exclusion is counted in `data_quality_summary`; nothing is silently deleted.

## Key insights (simulated data; the method matters more than the dollars)

* **Net sales** $3,777,137.75 over 56,190 orders; **average order value $67.22**; **gross margin 27.10%**.
* **Growth:** Jan–Sep 2026 net sales +2.42% vs Jan–Sep 2025, but gross margin slipped from 27.39% to 26.83%
  because simulated costs inflate faster (3.0%/yr) than prices (2.2%/yr). Classic margin squeeze.
* **Meat & Seafood** is the largest department (24.04% of sales) but has a thin 20.55% margin;
  **Deli & Prepared Foods** earns the highest margin (37.51%).
* **Private label** is 36.58% of sales and earns **32.52% margin vs 23.98% for national brands**: the main profit lever.
* **Online** is 13.87% of sales and growing; **SNAP/EBT** is 5.72% of sales and falls after June 2026
  (an assumption modeled on the 2026 benefit changes).
* **Customers:** about 148 new loyalty members per month; **Champions** (1,175 members) generate 38.17% of sales.
* **Baldwin #2577** is the largest of the five stores (26.08% of sales). Store-to-store differences in
  margin and basket size are mostly simulation noise, so I do not over-interpret them.

## Challenges and what I learned

* **No real data exists.** I turned that into a strength: I generated realistic messy data, calibrated it
  to cited public benchmarks, and labeled provenance everywhere.
* **Dates and times in several formats.** I learned to detect the format before converting, and to parse to ISO *before*
  ranking by date in de-duplication.
* **Valid nulls vs errors.** Guest shoppers are a valid blank; a missing sub-category is an error.
  Different decisions, both documented.
* **Join choice matters.** An `INNER JOIN` on customers would have erased about 22% of revenue.
* **Leading zeros.** Store 0577 must be text (`S0577`); identifiers are labels, not numbers.
* **Averages of percentages are wrong.** Margin % is total margin divided by total sales.
* **MySQL-specific traps.** `||` means OR (use `CONCAT`), `YEAR_MONTH` is a reserved word (backticks),
  `CAST(... AS INTEGER)` is not allowed (`SIGNED`), and CSV loading needs `local_infile` enabled on both server and client.
* **Money must be exact.** My SQLite prototype and the MySQL pipeline produced identical row counts but totals a few
  dollars apart (floating point vs `DECIMAL`). MySQL with `DECIMAL` is the official, reconciled result; an independent
  pandas recomputation matched row counts, orders, dates and times exactly.

## Tools

MySQL 8.0 / MySQL Workbench 8.0 CE (SQL cleaning, modeling, aggregation) · Python/pandas/NumPy (generation, verification) ·
Power BI Desktop (DAX, dashboard).

## Public sources (market context)

Ahold Delhoize USA quarterly results and trade coverage (Supermarket News, Grocery Dive, ESM);
U.S. Bureau of Labor Statistics CPI; Stop & Shop public store locator. Full list with URLs in my project documentation.
