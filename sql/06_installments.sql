-- 06. Installment payments: who pays in installments, and does it go with bigger baskets?
-- Credit-card orders only (installments only exist for cards). Orders paid with one card payment.

WITH card_orders AS (
    SELECT p.order_id, p.payment_installments, p.payment_value
    FROM order_payments p
    JOIN orders o ON o.order_id = p.order_id
    WHERE p.payment_type = 'credit_card'
      AND o.order_status NOT IN ('canceled', 'unavailable')
      AND p.order_id IN (SELECT order_id FROM order_payments GROUP BY order_id HAVING COUNT(*) = 1)
)
SELECT CASE
           WHEN payment_installments <= 1 THEN '1. single payment'
           WHEN payment_installments <= 3 THEN '2. 2-3 installments'
           WHEN payment_installments <= 6 THEN '3. 4-6 installments'
           ELSE                                '4. 7+ installments'
       END                                                  AS plan,
       COUNT(*)                                             AS orders,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)   AS pct_of_card_orders,
       ROUND(AVG(payment_value), 2)                         AS avg_order_brl,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY payment_value)::numeric, 2) AS median_order_brl
FROM card_orders
GROUP BY 1
ORDER BY 1;
