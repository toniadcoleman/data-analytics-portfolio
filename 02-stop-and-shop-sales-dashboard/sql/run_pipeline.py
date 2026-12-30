"""
run_pipeline.py (optional) - runs mysql/00 ... 09 in order using Python, instead of clicking in Workbench.
Most students just run ALL_IN_ONE.sql in MySQL Workbench; this is the scripted equivalent.

    pip install pymysql
    python3 mysql/run_pipeline.py --user root --password YOURPASSWORD --raw-dir "C:/StopShop_Baldwin_Project2TDC/data/raw/"
"""
import argparse, glob, os, re, time
import pymysql
from pymysql.constants import CLIENT

ap = argparse.ArgumentParser()
ap.add_argument("--host", default="127.0.0.1"); ap.add_argument("--port", type=int, default=3306)
ap.add_argument("--user", default="root"); ap.add_argument("--password", default=""); ap.add_argument("--socket", default=None)
ap.add_argument("--raw-dir", default="data/raw/", help="folder holding the raw CSV files (forward slashes, trailing slash)")
a = ap.parse_args()
raw_dir = os.path.abspath(a.raw_dir).replace("\\", "/").rstrip("/") + "/"

kw = dict(user=a.user, password=a.password, local_infile=True, client_flag=CLIENT.MULTI_STATEMENTS, charset="utf8mb4")
conn = pymysql.connect(unix_socket=a.socket, **kw) if a.socket else pymysql.connect(host=a.host, port=a.port, **kw)
cur = conn.cursor()
try: cur.execute("SET GLOBAL local_infile = 1")        # needs admin rights; harmless if already on
except Exception as e: print("note: could not set local_infile (", e, ")")

here = os.path.dirname(os.path.abspath(__file__))
for f in [f for f in sorted(glob.glob(os.path.join(here, "0*.sql"))) if "00a_" not in f]:
    sql = open(f, encoding="utf8").read().replace("C:/StopShop_Baldwin_Project2TDC/data/raw/", raw_dir)
    t = time.time()
    cur.execute(sql)
    while cur.nextset(): pass                           # consume every result of the multi-statement script
    print(f"  OK  {os.path.basename(f):<34}{time.time() - t:6.1f}s")
conn.commit(); conn.close()
print("Pipeline complete -> database stopshop_baldwin")
