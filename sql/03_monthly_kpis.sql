-- 03. Monthly marketplace KPIs: orders, buyers, GMV, average order value, month-over-month growth
-- Window: Jan 2017 - Aug 2018 (months outside it have almost no orders, see 02)

WITH order_value AS (
    SELECT order_id, SUM(price) AS items_value      -- GMV here = item prices, without freight
    FROM order_items
    GROUP BY order_id
),
monthly AS (
    SELECT DATE_TRUNC('month', o.order_purchase_timestamp)::date AS month,
           COUNT(*)                            AS orders,
           COUNT(DISTINCT c.customer_unique_id) AS buyers,
           SUM(v.items_value)                  AS gmv
    FROM orders o
    JOIN customers   c ON c.customer_id = o.customer_id
    JOIN order_value v ON v.order_id    = o.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
      AND o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp <  '2018-09-01'
    GROUP BY 1
)
SELECT month,
       orders,
       buyers,
       ROUND(gmv)                                    AS gmv_brl,
       ROUND(gmv / orders, 2)                        AS aov_brl,
       ROUND(100.0 * (gmv / LAG(gmv) OVER (ORDER BY month) - 1), 1) AS gmv_mom_pct
FROM monthly
ORDER BY month;
