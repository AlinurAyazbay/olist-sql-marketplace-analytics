-- 07. RFM segmentation: Recency, Frequency, Monetary value per real customer
-- Reference date = day after the last order in the analysis window.
-- Monetary = payment value (items + freight). Frequency is almost always 1 (see 04b),
-- so segments lean on recency and spend. This is a description of the base, not a target list.

WITH base AS (
    SELECT c.customer_unique_id,
           MAX(o.order_purchase_timestamp)      AS last_order,
           COUNT(DISTINCT o.order_purchase_timestamp::date) AS frequency,   -- purchase days, see 04b
           SUM(p.payment_value)                 AS monetary
    FROM orders o
    JOIN customers c      ON c.customer_id = o.customer_id
    JOIN order_payments p ON p.order_id    = o.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
      AND o.order_purchase_timestamp < '2018-09-01'
    GROUP BY c.customer_unique_id
),
scored AS (
    SELECT *,
           ('2018-09-01'::date - last_order::date)       AS recency_days,
           NTILE(4) OVER (ORDER BY last_order, customer_unique_id) AS r_score,   -- 4 = most recent
           NTILE(4) OVER (ORDER BY monetary, customer_unique_id)   AS m_score    -- 4 = highest spend
    FROM base
),
segmented AS (
    SELECT *,
           CASE
               WHEN frequency > 1                       THEN 'Repeat buyers'
               WHEN r_score = 4 AND m_score = 4         THEN 'New big spenders'
               WHEN r_score >= 3                        THEN 'Recent one-time buyers'
               WHEN m_score = 4                         THEN 'Lapsed big spenders'
               ELSE                                          'Lapsed small buyers'
           END AS segment
    FROM scored
)
SELECT segment,
       COUNT(*)                                            AS customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)  AS pct_customers,
       ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1) AS pct_payment_value,
       ROUND(AVG(recency_days))                            AS avg_recency_days,
       ROUND(AVG(monetary), 2)                             AS avg_spend_brl
FROM segmented
GROUP BY segment
ORDER BY pct_payment_value DESC;
