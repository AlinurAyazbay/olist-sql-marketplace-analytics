# Marketplace analytics in SQL: 100K e-commerce orders (Olist)

Product and business analysis of a real online marketplace in **PostgreSQL**: data checks, monthly KPIs, cohort retention, late delivery and reviews, installment payments, customer segments, and the design of an A/B test that follows from the findings.

Data: the public [Olist e-commerce dataset](https://github.com/olist/work-at-olist-data), 99,441 orders from Brazil (2016–2018) in 8 linked tables: orders, items, payments, reviews, customers, products, sellers, categories. Money is in Brazilian reais (BRL).

## Recommendations

1. **Start with the late sellers.** The worst 10% of sellers (63 of 627 with 30+ orders) handle 6.4% of orders but 15.6% of late deliveries; their late rate is 16.2% vs 6.1% for everyone else. A delivery-deadline policy for them targets the strongest link to bad reviews found here.
2. **Test a proactive delay message before rolling it out.** Late orders get 1–2 star reviews almost 7× as often as on-time orders (62% vs 9%). The A/B design below shows a realistic test needs a 10-point target effect to finish in about 2 months.
3. **Treat growth as acquisition, not loyalty.** Only 2.2% of customers ever come back on a later day, so retention work should be measured against the cost of new buyers, not assumed to pay off.

## Key findings

| # | Question | Finding |
|---|---|---|
| 1 | How do reviews relate to delivery? | 9.3% of on-time orders get a 1–2 star review, against 32% of orders 1–3 days late and 68% of orders 4–7 days late. 6.7% of delivered orders arrive late. |
| 2 | Is that just a regional effect? | No: inside each of the 8 largest states, late orders get 1–2 stars 52–73% of the time vs 8.6–11.2% on time (`05b`). |
| 3 | Are late deliveries concentrated? | Yes: the worst 10% of sellers carry 2.4× their share of late orders (`05c`). |
| 4 | Do customers come back? | Rarely. 3.0% of customers have 2+ orders, but many of those are one checkout split by seller on the same day; only **2.2%** buy again on a later day. Month-1 retention is below 1% in every cohort. |
| 5 | How did the business grow? | GMV (item prices) rose from BRL 120K in Jan 2017 to BRL 0.84–1.0M a month through 2018. November 2017 (Black Friday) was +52% month over month. |
| 6 | Who pays in installments? | 68% of card orders paid with one card are split into 2+ installments, the local equivalent of buy-now-pay-later. Orders with 7+ installments average BRL 332 vs BRL 101 for single payments (a correlation, not a cause). |
| 7 | How big would an A/B test need to be? | Baseline in 2018: 62.9% of late orders get 1–2 stars. Detecting a 5-point drop needs about 1,500 orders per group, about 8 months at the median 390 late orders a month (range 71–1,296). A 10-point drop needs about 2 months. |

![Late delivery and bad reviews](figures/delivery_vs_reviews.png)

## A/B test design (finding 7)

- **Treatment:** when an order misses its estimated delivery date, send the buyer a message with the new date. **Control:** no message.
- **Unit:** customer (`customer_unique_id`), so no one sees both versions.
- **Primary metric:** share of 1–2 star reviews among triggered orders.
- **Guardrails:** review rate (the message could change who leaves a review), cancellations and refunds, support contacts, message cost.
- **Sample size:** fixed in advance (`ab_test_design.py`, α = 0.05, power 80%); stop only when it is reached.

## Files

| File | Content |
|---|---|
| `sql/00_schema.sql`, `sql/01_load.sql` | Tables, keys, indexes; CSV load with `\copy` |
| `sql/02_data_quality.sql` | Statuses, thin months, missing dates, duplicate reviews, real customers vs order ids |
| `sql/03_monthly_kpis.sql` | Orders, buyers, GMV, average order value, month-over-month growth (`LAG`) |
| `sql/04_cohort_retention.sql` | Monthly cohorts by first purchase; retention in months 1, 2, 3, 6 (`AGE`, `FILTER`) |
| `sql/04b_repeat_rate.sql` | Share of customers who buy again on a later day |
| `sql/05_delivery_vs_reviews.sql` | Review scores by days late (`DISTINCT ON`, `CASE` buckets) |
| `sql/05b_delivery_by_state.sql` | The same pattern inside each large state |
| `sql/05c_late_by_seller.sql` | Late deliveries by seller decile (`NTILE`) |
| `sql/06_installments.sql`, `sql/06b_payment_mix.sql` | Basket size by installment plan (`PERCENTILE_CONT`); payment-type mix |
| `sql/07_rfm_segments.sql` | Recency / frequency / monetary segments: a description of the customer base |
| `ab_test_design.py` | Monthly baseline and sample size for the A/B test (standard library only) |
| `export_results.sh`, `make_figures.py` | Save every query to `results/`; draw the chart |

## How to run

```bash
bash download_data.sh                   # 8 CSVs, about 64 MB, into data/
createdb olist
psql -d olist -f sql/00_schema.sql
psql -d olist -f sql/01_load.sql        # run from the repo root
bash export_results.sh                  # runs sql/03-07 into results/*.csv
python3 ab_test_design.py
python3 make_figures.py                 # needs matplotlib
```

## Choices and limits

- Analysis window: January 2017 to August 2018; months outside it have only a handful of orders.
- Canceled and unavailable orders are excluded. Delivery analysis uses delivered orders with a delivery date and a review (646 delivered orders have no review); for the 547 orders with several reviews, the latest one is used.
- A real customer is `customer_unique_id`; `customer_id` changes with every order.
- "Payment value" in `07` includes freight; "GMV" in `03` is item prices only.
- All findings are observational. Late delivery and bad reviews are strongly associated, and the pattern holds within states, but only an experiment can show how much a fix would change.
- The data has no traffic or page views, so conversion funnels cannot be measured.

Data: [olist/work-at-olist-data](https://github.com/olist/work-at-olist-data) (MIT License). The raw CSVs are not stored in this repository.

Author: Alinur Ayazbay
