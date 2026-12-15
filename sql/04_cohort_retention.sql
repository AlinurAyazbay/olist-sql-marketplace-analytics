-- 04. Monthly cohort retention by real customer (customer_unique_id)
-- Cohort = month of first purchase. Retention in month k = share of the cohort that
-- bought again exactly k months after their first month.

WITH purchases AS (
    SELECT c.customer_unique_id,
           DATE_TRUNC('month', o.order_purchase_timestamp)::date AS month
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
),
first_month AS (
    SELECT customer_unique_id, MIN(month) AS cohort
    FROM purchases
    GROUP BY customer_unique_id
),
activity AS (
    SELECT DISTINCT f.cohort,
           p.customer_unique_id,
           (EXTRACT(YEAR FROM AGE(p.month, f.cohort)) * 12
            + EXTRACT(MONTH FROM AGE(p.month, f.cohort)))::int AS month_number
    FROM purchases p
    JOIN first_month f USING (customer_unique_id)
),
cohort_size AS (
    SELECT cohort, COUNT(*) AS customers FROM first_month GROUP BY cohort
)
SELECT a.cohort,
       s.customers,
       ROUND(100.0 * COUNT(*) FILTER (WHERE month_number = 1) / s.customers, 2) AS m1_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE month_number = 2) / s.customers, 2) AS m2_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE month_number = 3) / s.customers, 2) AS m3_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE month_number = 6) / s.customers, 2) AS m6_pct
FROM activity a
JOIN cohort_size s USING (cohort)
WHERE a.cohort BETWEEN '2017-01-01' AND '2018-02-01'   -- cohorts with at least 6 months to observe
GROUP BY a.cohort, s.customers
ORDER BY a.cohort;
