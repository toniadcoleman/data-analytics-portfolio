# 2012 Workplace Fatalities: An Exploratory Data Analysis in Excel
### Project 1, Hofstra University Data Analytics & Visualization Boot Camp
Author: Tonia D. Coleman. August 2026.

## Written report

* [Full EDA report (PDF, 13 pages)](Workplace_Fatalities_2012_EDA_Report.pdf)

## The question

In 2012, 4,617 workers died on the job across the fifty states. I examined whether the type of safety program a state runs (federal or state), how often it inspects workplaces, or how heavily it fines violations corresponds to how many workers die there.

**Short answer: none of them do.** Federal and state programs produce nearly identical fatality rates even though they operate very differently, and inspection frequency explains only about 1.5% of the difference in fatality rates between states. What the most dangerous states share is an economy built on oil, mining, agriculture and fishing.

## Data, cleaning and verification

* **Source:** the AFL-CIO's *Death on the Job: The Toll of Neglect* data for all 50 states (deaths and injuries for calendar 2012; penalties for fiscal 2013).
* **Cleaning:** split state names from GPS coordinates stored in the same cell; removed three empty rows and a national-totals row (leaving it in would have doubled the average deaths per state from 92 to 181); kept eight states with no injury figures as **blank, not zero**, because "never reported" is not the same as "nobody was hurt." Every change is recorded on the workbook's Cleaning Log tab.
* **Verification:** a duplicate check (each state appears once) and a reconciliation of the cleaned total (4,617 deaths) against the published national figure (4,628), a 0.2% difference.
* **Skew:** fatality rates are right-skewed (mean 4.32 vs median 3.50 per 100,000 workers), so I report both the average and the middle value throughout.

## Findings

| Question | Answer |
|---|---|
| Which program has the higher fatality rate? | Federal on average (4.42 vs 4.18 per 100,000), but the order **reverses** on the median (3.40 vs 3.50). One state, North Dakota (17.7), drives the federal average. No real difference. |
| Which state-program state has the most injuries and illnesses? | California (345,400), more than three times Michigan. Adjusted for workforce size, California's injury rate (4.0 per 100) is ordinary and its fatality rate (2.3) is among the lowest. |
| Is inspection frequency related to fatality rate? | No meaningful relationship: correlation 0.12, R² = 0.015. |
| Do the two systems enforce differently? | Yes. State programs have more inspectors (49 vs 31) and inspect nearly twice as fast (90 vs 149 years); federal programs fine more than twice as much ($1,983 vs $891). Same fatality outcome. |

![Fatality rate by program type](images/fatality-rate-by-program-boxplot.png)

![Inspection frequency vs fatality rate](images/inspection-vs-fatality-scatter.png)

## Interactive workbook

The workbook opens on a README tab and includes an **Interactive Dashboard**: a PivotTable with four slicers (Program, Region, Inspection Speed Band and Fatality Risk Tier). Two of the slicers use columns I created: speed bands with round, readable thresholds, and risk tiers set at the data's quartiles.

![Interactive dashboard](images/interactive-dashboard.png)

**Excel features used:** Text to Columns, COUNT / AVERAGE / MEDIAN / STDEV.S / QUARTILE.INC / CORREL / COUNTIF / nested IF / SWITCH, Excel Tables, PivotTables, slicers, a histogram with a custom bin width, a box-and-whisker chart, and a scatter plot with a linear trend line.

## Files

| File | Contents |
|---|---|
| `Workplace_Fatalities_2012_EDA_Workbook.xlsx` | The cleaned data, cleaning log, descriptive statistics, charts and the interactive dashboard |
| `Workplace_Fatalities_2012_EDA_Report.pdf` | The full 13-page report: methodology, findings, limitations and ideas for improvement |
