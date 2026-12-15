-- 06b. Payment mix: share of orders and of payment value by payment type
-- (canceled and unavailable orders excluded, as in 06)

SELECT p.payment_type,
       COUNT(DISTINCT p.order_id)                                              AS orders,
       ROUND(100.0 * SUM(p.payment_value) / SUM(SUM(p.payment_value)) OVER (), 1) AS pct_of_payment_value
FROM order_payments p
JOIN orders o ON o.order_id = p.order_id
WHERE o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY p.payment_type
ORDER BY orders DESC;
