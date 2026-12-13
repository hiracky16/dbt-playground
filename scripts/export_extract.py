"""dbt が作った抽出結果を CSV に書き出し、Lean の検証器に渡す。"""

import sys

import duckdb

DB_PATH = "/duckdb/dbt.duckdb"
MODEL = sys.argv[1] if len(sys.argv) > 1 else "new_customers_2017_01"
OUT = f"lean/data/{MODEL}.csv"

con = duckdb.connect(DB_PATH, read_only=True)
con.execute(f"copy (select customer_id from main.{MODEL}) to '{OUT}' (header)")
n = con.execute(f"select count(*) from main.{MODEL}").fetchone()[0]
print(f"exported {n} rows -> {OUT}")
