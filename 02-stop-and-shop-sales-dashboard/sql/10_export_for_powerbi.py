"""
10_export_for_powerbi.py   (MySQL version)
===========================================
Exports the STAR SCHEMA (what Power BI imports and models) plus an SQL
"ANSWER KEY" (the same metrics computed in SQL, so you can check your DAX).

You only need this if you want to RE-create the CSVs from your own MySQL
database. The finished CSVs are already in data/exports_for_powerbi/.
(No Python? In MySQL Workbench you can do the same by hand: run
 SELECT * FROM fact_sales_lines; then click "Export recordset to an external file"
 in the result grid toolbar and choose CSV. Or right-click a table in the
 Navigator > Table Data Export Wizard.)

Usage (from the project root):
    pip install pymysql pandas
    python3 mysql/10_export_for_powerbi.py --user root --password YOURPASSWORD
Optional: --host 127.0.0.1 --port 3306 --db stopshop_baldwin
"""
import argparse, os
import pandas as pd
import pymysql, warnings
warnings.filterwarnings("ignore", message="pandas only supports SQLAlchemy")

ap = argparse.ArgumentParser()
ap.add_argument("--host", default="127.0.0.1"); ap.add_argument("--port", type=int, default=3306)
ap.add_argument("--user", default="root");      ap.add_argument("--password", default="")
ap.add_argument("--db", default="stopshop_baldwin"); ap.add_argument("--socket", default=None)
a = ap.parse_args()

OUT = "data/exports_for_powerbi"
KEY = f"{OUT}/sql_answer_key"
os.makedirs(KEY, exist_ok=True)
kw = dict(user=a.user, password=a.password, database=a.db, charset="utf8mb4")
conn = pymysql.connect(unix_socket=a.socket, **kw) if a.socket else pymysql.connect(host=a.host, port=a.port, **kw)

def q(sql):
    # coerce_float turns MySQL DECIMAL values into ordinary numbers so the CSV is tidy
    return pd.read_sql(sql, conn, coerce_float=True)

# TIME columns would print as "0 days 08:01:02" in a CSV; format them as text HH:MM:SS
fact_cols = q("""SELECT column_name AS c FROM information_schema.columns
                 WHERE table_schema = DATABASE() AND table_name = 'fact_sales_lines' ORDER BY ordinal_position""")["c"]
fact_sql = "SELECT " + ", ".join("TIME_FORMAT(order_time,'%H:%i:%s') AS order_time" if c == "order_time" else c for c in fact_cols) + " FROM fact_sales_lines"

star = {
    "fact_sales_lines": (fact_sql, "fact_sales_lines.csv"),
    "dim_store":        ("SELECT * FROM clean_stores", "dim_store.csv"),
    "dim_product":      ("SELECT * FROM clean_products", "dim_product.csv"),
    "dim_customer":     ("SELECT * FROM dim_customer", "dim_customer.csv"),
    "dim_date":         ("SELECT * FROM dim_date", "dim_date.csv"),
    "market_context":   ("SELECT Source, Metric, Period, Value, Unit, SourceURL FROM raw_market_context ORDER BY rid", "market_context.csv"),
}
for name, (sql, fn) in star.items():
    df = q(sql); df.to_csv(f"{OUT}/{fn}", index=False)
    print(f"star schema  {name:<17}{len(df):>9,} rows -> {fn}")

views = {
    "vw_monthly_sales": "total_sales_over_time.csv", "vw_sales_by_department": "sales_by_department.csv",
    "vw_sales_by_store": "sales_by_store.csv", "vw_sales_by_customer_town": "sales_by_customer_town.csv",
    "vw_customer_acquisition": "customer_acquisition_rate.csv", "vw_first_purchase": "first_purchase_by_month.csv",
    "vw_aov_by_month": "average_order_value_by_month.csv", "vw_average_order_value_overall": "average_order_value_overall.csv",
    "vw_channel_mix": "channel_mix.csv", "vw_payment_mix": "payment_mix.csv",
    "vw_private_label_by_month": "private_label_by_month.csv", "vw_daypart_heatmap": "daypart_heatmap.csv",
    "vw_top_products": "top_products.csv", "vw_segment_summary": "customer_segment_summary.csv",
    "vw_kpi_summary": "kpi_summary.csv",
}
for v, fn in views.items():
    df = q(f"SELECT * FROM {v}"); df.to_csv(f"{KEY}/{fn}", index=False)
    print(f"answer key   {v:<32}{len(df):>5,} rows -> {fn}")
q("SELECT * FROM data_quality_summary ORDER BY sort_no").to_csv(f"{KEY}/data_quality_summary.csv", index=False)
conn.close()
print("done")
