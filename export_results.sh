#!/usr/bin/env bash
# Runs every analysis query and saves its output to results/<name>.csv (one table per file)
set -euo pipefail
mkdir -p results
for f in sql/0[2-7]*.sql; do
  name=$(basename "$f" .sql)
  [ "$name" = "02_data_quality" ] && continue   # several small checks, printed only
  psql -d olist -q --csv -f "$f" > "results/$name.csv"
  echo "saved results/$name.csv"
done
