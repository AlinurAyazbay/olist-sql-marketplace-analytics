-- 05. How are review scores associated with late delivery?
-- Delivered orders with a delivery date and one review (orders with several reviews: latest one).

WITH last_review AS (
    SELECT DISTINCT ON (order_id) order_id, review_score
    FROM order_reviews
    ORDER BY order_id, review_answer_timestamp DESC
),
delivered AS (
    SELECT o.order_id,
           r.review_score,
           (o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date) AS days_late
    FROM orders o
    JOIN last_review r ON r.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
)
SELECT CASE
           WHEN days_late <= 0  THEN '1. on time or early'
           WHEN days_late <= 3  THEN '2. 1-3 days late'
           WHEN days_late <= 7  THEN '3. 4-7 days late'
           WHEN days_late <= 14 THEN '4. 8-14 days late'
           ELSE                      '5. 15+ days late'
       END                                                         AS delivery,
       COUNT(*)                                                    AS orders,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)          AS pct_of_orders,
       ROUND(AVG(review_score), 2)                                 AS avg_score,
       ROUND(100.0 * AVG((review_score <= 2)::int), 1)             AS low_score_pct   -- 1 or 2 stars
FROM delivered
GROUP BY 1
ORDER BY 1;
