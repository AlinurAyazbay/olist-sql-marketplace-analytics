"""
A/B test design for a fix suggested by analysis 05 (late delivery goes with bad reviews).

Treatment: when an order has not arrived by its estimated delivery date, the buyer gets a
proactive message with the new date. Control: no message.
- Trigger: order not delivered by order_estimated_delivery_date.
- Unit of randomization: customer_unique_id (so one person never sees both versions).
- Primary metric: share of 1-2 star reviews among triggered orders.
- Guardrails: review rate (the message could change WHO leaves a review), cancellations and
  refunds, support contacts, and message cost.

Baseline and volume come from the database (run after sql/01_load.sql).
Usage: python3 ab_test_design.py      (needs psql on PATH and a database named "olist")
"""
import math
import statistics
import subprocess
from statistics import NormalDist

MONTHLY_SQL = """
WITH lr AS (
    SELECT DISTINCT ON (order_id) order_id, review_score
    FROM order_reviews ORDER BY order_id, review_answer_timestamp DESC
)
SELECT DATE_TRUNC('month', o.order_purchase_timestamp)::date AS month,
       COUNT(*)                                   AS late_orders,
       SUM((r.review_score <= 2)::int)            AS low_scores
FROM orders o JOIN lr r USING (order_id)
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date
  AND o.order_purchase_timestamp >= '2018-01-01' AND o.order_purchase_timestamp < '2018-09-01'
GROUP BY 1 ORDER BY 1;
"""


def monthly_late():
    out = subprocess.run(["psql", "-d", "olist", "-At", "-F", ",", "-c", MONTHLY_SQL],
                         capture_output=True, text=True, check=True).stdout.strip()
    rows = [line.split(",") for line in out.splitlines()]
    return [(m, int(n), int(low)) for m, n, low in rows]


def n_per_group(p1, p2, alpha=0.05, power=0.80):
    """Sample size per group for a two-sided test of two proportions."""
    z_a = NormalDist().inv_cdf(1 - alpha / 2)
    z_b = NormalDist().inv_cdf(power)
    p_bar = (p1 + p2) / 2
    num = (z_a * math.sqrt(2 * p_bar * (1 - p_bar))
           + z_b * math.sqrt(p1 * (1 - p1) + p2 * (1 - p2))) ** 2
    return math.ceil(num / (p1 - p2) ** 2)


if __name__ == "__main__":
    months = monthly_late()
    counts = [n for _, n, _ in months]
    print("Late delivered orders with a review, by purchase month (2018):")
    for m, n, low in months:
        print(f"  {m}: {n:>5} late orders, {low / n:.0%} got 1-2 stars")

    baseline = sum(low for *_, low in months) / sum(counts)
    median_n, low_n, high_n = statistics.median(counts), min(counts), max(counts)
    print(f"\nBaseline (Jan-Aug 2018): {baseline:.1%} of late orders get a 1-2 star review")
    print(f"Late orders per month: median {median_n:.0f}, range {low_n}-{high_n}\n")

    print(f"{'MDE (abs.)':>11} | {'n per group':>11} | {'total':>6} | months at median volume")
    for mde in (0.05, 0.08, 0.10):
        n = n_per_group(baseline, baseline - mde)
        print(f"{mde:>10.0%}  | {n:>11,} | {2 * n:>6,} | {2 * n / median_n:.1f}")
    print("\nVolume swings a lot month to month, so treat durations as rough; "
          "fix the sample size in advance and stop only when it is reached.")
