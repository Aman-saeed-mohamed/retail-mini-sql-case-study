-- Revenue by month (completed orders only)
WITH oi AS (
  SELECT oi.*, o.order_date, o.order_status
  FROM order_items oi
  JOIN orders o ON o.order_id = oi.order_id
)
SELECT strftime('%Y-%m', order_date) AS ym,
       ROUND(SUM(CASE WHEN order_status='completed' THEN quantity * unit_price ELSE 0 END), 2) AS revenue
FROM oi
GROUP BY ym
ORDER BY ym;

-- Top 10 customers by revenue
WITH sales AS (
  SELECT o.customer_id,
         SUM(CASE WHEN o.order_status='completed' THEN oi.quantity * oi.unit_price ELSE 0 END) AS rev
  FROM orders o
  JOIN order_items oi ON oi.order_id = o.order_id
  GROUP BY o.customer_id
)
SELECT c.customer_id, c.first_name || ' ' || c.last_name AS customer_name, c.region, ROUND(s.rev,2) AS revenue
FROM sales s
JOIN customers c ON c.customer_id = s.customer_id
ORDER BY revenue DESC
LIMIT 10;

-- Revenue by category and region (completed only)
SELECT p.category, c.region,
       ROUND(SUM(CASE WHEN o.order_status='completed' THEN oi.quantity * oi.unit_price ELSE 0 END),2) AS revenue
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
JOIN products p ON p.product_id = oi.product_id
JOIN customers c ON c.customer_id = o.customer_id
GROUP BY p.category, c.region
ORDER BY revenue DESC;

-- Average order value (AOV) for completed orders
WITH order_rev AS (
  SELECT o.order_id,
         SUM(CASE WHEN o.order_status='completed' THEN oi.quantity * oi.unit_price ELSE 0 END) AS order_revenue
  FROM orders o
  JOIN order_items oi ON oi.order_id = o.order_id
  GROUP BY o.order_id
)
SELECT ROUND(AVG(order_revenue),2) AS avg_order_value
FROM order_rev
WHERE order_revenue > 0;

-- New vs returning customer revenue split (by month)
WITH first_order AS (
  SELECT customer_id, MIN(order_date) AS first_order_date
  FROM orders
  WHERE order_status='completed'
  GROUP BY customer_id
),
labeled AS (
  SELECT o.order_id, o.customer_id, o.order_date,
         CASE WHEN date(o.order_date) = date(f.first_order_date) THEN 'New' ELSE 'Returning' END AS cust_type
  FROM orders o
  JOIN first_order f ON f.customer_id = o.customer_id
)
SELECT strftime('%Y-%m', o.order_date) AS ym, cust_type,
       ROUND(SUM(oi.quantity * oi.unit_price),2) AS revenue
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
JOIN labeled l ON l.order_id = o.order_id
WHERE o.order_status='completed'
GROUP BY ym, cust_type
ORDER BY ym, cust_type;

-- Repeat purchase rate (% customers with 2+ completed orders)
WITH completed_orders AS (
  SELECT customer_id, COUNT(*) AS n_orders
  FROM orders
  WHERE order_status='completed'
  GROUP BY customer_id
)
SELECT ROUND(100.0 * SUM(CASE WHEN n_orders >= 2 THEN 1 ELSE 0 END) / COUNT(*), 2) AS repeat_purchase_rate_pct
FROM completed_orders;

-- Basket size (avg items per completed order)
WITH completed_items AS (
  SELECT o.order_id, SUM(oi.quantity) AS items
  FROM orders o
  JOIN order_items oi ON oi.order_id = o.order_id
  WHERE o.order_status='completed'
  GROUP BY o.order_id
)
SELECT ROUND(AVG(items),2) AS avg_items_per_order
FROM completed_items;