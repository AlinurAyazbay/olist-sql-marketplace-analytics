-- 05b. Robustness check for 05: does the late-delivery pattern hold inside each region?
-- If it were only a regional effect (remote states = late AND unhappy), it would shrink here.

WITH last_review AS (
    SELECT DISTINCT ON (order_id) order_id, review_score
    FROM order_reviews
    ORDER BY order_id, review_answer_timestamp DESC
),
delivered AS (
    SELECT c.customer_state,
           r.review_score,
           (o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date) AS is_late
    FROM orders o
    JOIN customers   c ON c.customer_id = o.customer_id
    JOIN last_review r ON r.order_id    = o.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
)
SELECT customer_state,
       COUNT(*)                                                          AS orders,
       ROUND(100.0 * AVG(is_late::int), 1)                               AS late_pct,
       ROUND(100.0 * AVG((review_score <= 2)::int) FILTER (WHERE NOT is_late), 1) AS low_score_on_time_pct,
       ROUND(100.0 * AVG((review_score <= 2)::int) FILTER (WHERE is_late), 1)     AS low_score_late_pct
FROM delivered
GROUP BY customer_state
HAVING COUNT(*) >= 2000          -- the 8 largest states, 86% of these orders
ORDER BY orders DESC;
