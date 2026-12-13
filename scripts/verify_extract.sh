#!/usr/bin/env bash
# dbt で抽出 → 結果を書き出し → Lean で「仕様を満たすか」を検証する
set -euo pipefail
cd "$(dirname "$0")/.."

dbt seed --quiet
dbt build --select +new_customers_2017_01 --exclude resource_type:seed "$@"
python scripts/export_extract.py new_customers_2017_01

cd lean
lake build
lake exe check ../jaffle-data/raw_orders.csv data/new_customers_2017_01.csv
