#!/usr/bin/env bash
# Downloads the Olist public dataset (8 CSVs) into data/
set -euo pipefail
BASE="https://raw.githubusercontent.com/olist/work-at-olist-data/master/datasets"
mkdir -p data
for f in olist_orders_dataset olist_customers_dataset olist_order_items_dataset \
         olist_order_payments_dataset olist_order_reviews_dataset olist_products_dataset \
         olist_sellers_dataset product_category_name_translation; do
  curl -sSf -o "data/$f.csv" "$BASE/$f.csv"
  echo "downloaded $f.csv"
done
