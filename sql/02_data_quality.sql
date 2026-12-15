-- 02. Data quality checks before any analysis

-- a) Order statuses: most analysis below uses delivered orders only
SELECT order_status, COUNT(*) AS orders,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct
FROM orders
GROUP BY order_status
ORDER BY orders DESC;

-- b) Orders per month: shows thin months at both ends of the data
SELECT DATE_TRUNC('month', order_purchase_timestamp)::date AS month, COUNT(*) AS orders
FROM orders
GROUP BY 1
ORDER BY 1;

-- c) Delivered orders with no delivery date (cannot be used for delivery analysis)
SELECT COUNT(*) AS delivered_without_date
FROM orders
WHERE order_status = 'delivered' AND order_delivered_customer_date IS NULL;

-- d) Orders with more than one review row
SELECT COUNT(*) AS orders_with_multiple_reviews
FROM (SELECT order_id FROM order_reviews GROUP BY order_id HAVING COUNT(*) > 1) t;

-- e) customer_id is per order; customer_unique_id is the real person
SELECT COUNT(DISTINCT customer_id)        AS customer_ids,
       COUNT(DISTINCT customer_unique_id) AS unique_people
FROM customers;
