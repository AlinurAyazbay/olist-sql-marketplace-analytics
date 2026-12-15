-- 05c. Are late deliveries spread evenly across sellers, or concentrated?
-- Sellers with at least 30 delivered orders, ranked by their own late rate.

WITH order_seller AS (
    SELECT DISTINCT o.order_id, i.seller_id,
           (o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date) AS is_late
    FROM orders o
    JOIN order_items i ON i.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
),
per_seller AS (
    SELECT seller_id, COUNT(*) AS orders, SUM(is_late::int) AS late_orders
    FROM order_seller
    GROUP BY seller_id
    HAVING COUNT(*) >= 30
),
ranked AS (
    SELECT *, NTILE(10) OVER (ORDER BY late_orders::numeric / orders DESC, seller_id) AS decile
    FROM per_seller
)
SELECT CASE WHEN decile = 1 THEN 'worst 10% of sellers' ELSE 'other 90% of sellers' END AS sellers_group,
       COUNT(*)                                                    AS sellers,
       SUM(orders)                                                 AS orders,
       ROUND(100.0 * SUM(orders) / SUM(SUM(orders)) OVER (), 1)    AS pct_of_orders,
       ROUND(100.0 * SUM(late_orders) / SUM(SUM(late_orders)) OVER (), 1) AS pct_of_late_orders,
       ROUND(100.0 * SUM(late_orders) / SUM(orders), 1)            AS late_rate_pct
FROM ranked
GROUP BY 1
ORDER BY 1 DESC;
