--Q1 Order status breakdown
SELECT order_status, COUNT(*) AS num_orders
FROM orders
GROUP BY order_status
ORDER BY num_orders DESC;

--Q2 Total revenue
SELECT SUM(payment_value) AS total_revenue 
FROM order_payments;

--Q3 Revenue by month
SELECT 
    YEAR(o.order_purchase_timestamp)  AS yr,
    MONTH(o.order_purchase_timestamp) AS mth,
    SUM(p.payment_value)              AS revenue,
    COUNT(DISTINCT o.order_id)        AS num_orders
FROM orders AS o
JOIN order_payments AS p ON o.order_id = p.order_id
GROUP BY YEAR(o.order_purchase_timestamp), MONTH(o.order_purchase_timestamp)
ORDER BY yr, mth;

--Q4 Delivery performance 
SELECT 
    FORMAT(COUNT(*), 'N0') AS delivered_orders,
    CAST(AVG(CAST(DATEDIFF(day, order_purchase_timestamp, order_delivered_customer_date) AS FLOAT)) AS DECIMAL(10,2)) AS avg_delivery_days,
    FORMAT(SUM(CASE WHEN order_delivered_customer_date > order_estimated_delivery_date THEN 1 ELSE 0 END), 'N0') AS late_orders,
    CAST(CAST(SUM(CASE WHEN order_delivered_customer_date > order_estimated_delivery_date THEN 1 ELSE 0 END) AS FLOAT) / COUNT(*) * 100 AS DECIMAL(10,2)) AS late_pct
FROM orders
WHERE order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL;

--Q5 Top product categogies 
SELECT TOP 10
    t.column2                  AS category,
    FORMAT(SUM(i.price), 'N0') AS revenue,
    COUNT(*)                   AS items_sold
FROM order_items AS i
JOIN products AS p ON i.product_id = p.product_id
JOIN category_name_translation AS t ON p.product_category_name = t.column1
GROUP BY t.column2
ORDER BY SUM(i.price) DESC;

--Q6 Payment methods 
SELECT 
    payment_type,
    FORMAT(COUNT(*), 'N0') AS num_payments
FROM order_payments
GROUP BY payment_type
ORDER BY COUNT(*) DESC;

--Q7 Customer retention 
SELECT 
    CASE WHEN order_count = 1 THEN 'One-time' ELSE 'Repeat' END AS customer_type,
    COUNT(*) AS num_customers
FROM (
    SELECT c.customer_unique_id, COUNT(DISTINCT o.order_id) AS order_count
    FROM orders AS o
    JOIN customers AS c ON o.customer_id = c.customer_id
    GROUP BY c.customer_unique_id
) AS sub
GROUP BY CASE WHEN order_count = 1 THEN 'One-time' ELSE 'Repeat' END;

--Q8 Delivery by state 
SELECT TOP 10
    c.customer_state AS state,
    COUNT(*) AS delivered_orders,
    CAST(AVG(CAST(DATEDIFF(day, o.order_purchase_timestamp, o.order_delivered_customer_date) AS FLOAT)) AS DECIMAL(10,2)) AS avg_delivery_days
FROM orders AS o
JOIN customers AS c ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
ORDER BY avg_delivery_days DESC;