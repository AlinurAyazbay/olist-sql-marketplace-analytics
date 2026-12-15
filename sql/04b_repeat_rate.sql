-- 04b. What share of customers ever buy again?
-- A repeat purchase = an order on a LATER DAY than the first one. Several orders placed on the
-- same day are usually one checkout split by seller, so they do not count as coming back.

WITH days_per_person AS (
    SELECT c.customer_unique_id,
           COUNT(*)                                          AS orders,
           COUNT(DISTINCT o.order_purchase_timestamp::date)  AS purchase_days
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY c.customer_unique_id
)
SELECT COUNT(*)                                          AS customers,
       ROUND(100.0 * AVG((orders > 1)::int), 2)          AS with_2plus_orders_pct,
       ROUND(100.0 * AVG((purchase_days > 1)::int), 2)   AS repeat_customer_pct
FROM days_per_person;
