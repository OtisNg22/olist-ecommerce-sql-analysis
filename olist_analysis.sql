--Run 00_setup_olist.sql once first.  It renames the translation table's columns
--and removes its leftover header row, which Q5 below relies on.

--Q1 Order status breakdown
SELECT order_status, COUNT(*) AS num_orders
FROM orders
GROUP BY order_status
ORDER BY num_orders DESC;

--Q2 Total money paid (includes freight)
SELECT SUM(payment_value) AS gmv_paid
FROM order_payments;

--Q3 Revenue by month
SELECT
    YEAR(o.order_purchase_timestamp)  AS yr,
    MONTH(o.order_purchase_timestamp) AS mth,
    SUM(p.payment_value)              AS gmv_paid,
    COUNT(DISTINCT o.order_id)        AS num_orders
FROM orders AS o
JOIN order_payments AS p ON o.order_id = p.order_id
GROUP BY YEAR(o.order_purchase_timestamp), MONTH(o.order_purchase_timestamp)
ORDER BY yr, mth;

--Q4 Delivery performance.  Late = delivered on a later calendar day than promised.
--    "is_late" is worked out once in the inner query, then we just add it up.
SELECT
    COUNT(*)                                                  AS delivered_orders,
    CAST(AVG(CAST(delivery_days AS FLOAT)) AS DECIMAL(10,2))  AS avg_delivery_days,
    SUM(is_late)                                             AS late_orders,
    CAST(100.0 * SUM(is_late) / COUNT(*) AS DECIMAL(5,2))     AS late_pct
FROM (
    SELECT
        DATEDIFF(day, order_purchase_timestamp, order_delivered_customer_date) AS delivery_days,
        CASE WHEN CAST(order_delivered_customer_date AS DATE)
                > CAST(order_estimated_delivery_date AS DATE) THEN 1 ELSE 0 END AS is_late
    FROM orders
    WHERE order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL
) AS o;

--Q5 Top 10 product categories by sales (item price, no freight)
--   'unknown' catches the items whose product has no category at all.
SELECT TOP 10
    COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category,
    ROUND(SUM(i.price), 0)                                                        AS product_sales,
    COUNT(*)                                                                      AS items_sold
FROM order_items AS i
JOIN products AS p ON i.product_id = p.product_id
LEFT JOIN category_name_translation AS t ON p.product_category_name = t.product_category_name
GROUP BY COALESCE(t.product_category_name_english, p.product_category_name, 'unknown')
ORDER BY product_sales DESC;

--Q6 Payment methods (by payment records and by orders)
SELECT
    payment_type,
    COUNT(*)                 AS payment_records,
    COUNT(DISTINCT order_id) AS orders
FROM order_payments
GROUP BY payment_type
ORDER BY orders DESC;

--Q7 One-time vs repeat customers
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

--Q8 Delivery by state: where the late orders are (states with 100+ orders)
SELECT
    state,
    COUNT(*)                                                 AS delivered_orders,
    CAST(AVG(CAST(delivery_days AS FLOAT)) AS DECIMAL(10,2)) AS avg_delivery_days,
    SUM(is_late)                                            AS late_orders,
    CAST(100.0 * SUM(is_late) / COUNT(*) AS DECIMAL(5,2))    AS late_pct
FROM (
    SELECT
        c.customer_state AS state,
        DATEDIFF(day, o.order_purchase_timestamp, o.order_delivered_customer_date) AS delivery_days,
        CASE WHEN CAST(o.order_delivered_customer_date AS DATE)
                > CAST(o.order_estimated_delivery_date AS DATE) THEN 1 ELSE 0 END AS is_late
    FROM orders AS o
    JOIN customers AS c ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
) AS t
GROUP BY state
HAVING COUNT(*) >= 100
ORDER BY late_orders DESC;

--Q9 Review stars: late vs on-time orders
--   A few orders carry two reviews, so count orders, not review rows.
SELECT
    CASE WHEN is_late = 1 THEN 'Late' ELSE 'On time' END    AS delivery,
    COUNT(DISTINCT order_id)                                AS orders,
    CAST(AVG(CAST(review_score AS FLOAT)) AS DECIMAL(4,2))  AS avg_stars
FROM (
    SELECT
        o.order_id,
        r.review_score,
        CASE WHEN CAST(o.order_delivered_customer_date AS DATE)
                > CAST(o.order_estimated_delivery_date AS DATE) THEN 1 ELSE 0 END AS is_late
    FROM orders AS o
    JOIN order_reviews AS r ON r.order_id = o.order_id
    WHERE o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
) AS t
GROUP BY is_late;

--Q10 Stars by delivery speed AND whether the promise was kept
--    The bands are numbered so they sort in time order, not alphabetically.
SELECT
    CASE WHEN delivery_days <= 7  THEN '1: 0-7'
         WHEN delivery_days <= 14 THEN '2: 8-14'
         WHEN delivery_days <= 21 THEN '3: 15-21'
         ELSE '4: 22+' END                                  AS speed_band,
    CASE WHEN is_late = 1 THEN 'Late' ELSE 'On time' END    AS delivery,
    COUNT(DISTINCT order_id)                                AS orders,
    CAST(AVG(CAST(review_score AS FLOAT)) AS DECIMAL(4,2))  AS avg_stars
FROM (
    SELECT
        o.order_id,
        DATEDIFF(day, o.order_purchase_timestamp, o.order_delivered_customer_date) AS delivery_days,
        r.review_score,
        CASE WHEN CAST(o.order_delivered_customer_date AS DATE)
                > CAST(o.order_estimated_delivery_date AS DATE) THEN 1 ELSE 0 END AS is_late
    FROM orders AS o
    JOIN order_reviews AS r ON r.order_id = o.order_id
    WHERE o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
) AS t
GROUP BY
    CASE WHEN delivery_days <= 7  THEN '1: 0-7'
         WHEN delivery_days <= 14 THEN '2: 8-14'
         WHEN delivery_days <= 21 THEN '3: 15-21'
         ELSE '4: 22+' END,
    is_late
ORDER BY speed_band, delivery;

--Q11 Repeat rate by whether the customer's first order was late
--    Number every order the customer made, THEN keep the first one.
--    Filtering to delivered orders first would make "first" mean "first delivered".
SELECT
    CASE WHEN first_is_late = 1 THEN 'First order late' ELSE 'First order on time' END AS first_order,
    COUNT(*)                                                     AS customers,
    SUM(CASE WHEN total_orders > 1 THEN 1 ELSE 0 END)            AS came_back,
    CAST(100.0 * SUM(CASE WHEN total_orders > 1 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS repeat_pct
FROM (
    SELECT
        o.order_status,
        o.order_delivered_customer_date,
        ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id
                           ORDER BY o.order_purchase_timestamp, o.order_id) AS seq,
        COUNT(*)     OVER (PARTITION BY c.customer_unique_id) AS total_orders,
        CASE WHEN CAST(o.order_delivered_customer_date AS DATE)
                > CAST(o.order_estimated_delivery_date AS DATE) THEN 1 ELSE 0 END AS first_is_late
    FROM orders AS o
    JOIN customers AS c ON c.customer_id = o.customer_id
) AS t
WHERE seq = 1
  AND order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL
GROUP BY first_is_late;
-- Result: on time 86,904 customers, 2,716 back (3.13%); late 6,344, 161 back (2.54%)

--Q12 Late rate by month
SELECT
    purchase_month,
    COUNT(*)                                             AS delivered_orders,
    SUM(is_late)                                        AS late_orders,
    CAST(100.0 * SUM(is_late) / COUNT(*) AS DECIMAL(5,1)) AS late_pct
FROM (
    SELECT
        FORMAT(order_purchase_timestamp, 'yyyy-MM') AS purchase_month,
        CASE WHEN CAST(order_delivered_customer_date AS DATE)
                > CAST(order_estimated_delivery_date AS DATE) THEN 1 ELSE 0 END AS is_late
    FROM orders
    WHERE order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL
) AS t
GROUP BY purchase_month
ORDER BY purchase_month;

--Q13 Stars by how badly the promise was missed
--    days_late is negative when the parcel beat the promise, so -days_late is days early.
SELECT
    CASE WHEN days_late <= 0 THEN '1: on time'
         WHEN days_late <= 3 THEN '2: 1-3 days late'
         ELSE '3: 4+ days late' END                        AS promise,
    COUNT(DISTINCT order_id)                               AS orders,
    CAST(AVG(CAST(review_score AS FLOAT)) AS DECIMAL(4,2)) AS avg_stars,
    CAST(AVG(-1.0 * days_late) AS DECIMAL(5,1))            AS avg_days_early
FROM (
    SELECT
        o.order_id,
        r.review_score,
        DATEDIFF(day, o.order_estimated_delivery_date, o.order_delivered_customer_date) AS days_late
    FROM orders AS o
    JOIN order_reviews AS r ON r.order_id = o.order_id
    WHERE o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
) AS t
GROUP BY CASE WHEN days_late <= 0 THEN '1: on time'
              WHEN days_late <= 3 THEN '2: 1-3 days late'
              ELSE '3: 4+ days late' END
ORDER BY promise;
-- Result: on time 4.29 stars (13.5 days early); 1-3 days late 3.29; 4+ days late 1.86

--Q14 Late rate by region and peak period
--    Shows that Rio's problem is mostly a peak-season problem.
SELECT
    CASE WHEN state = 'RJ' THEN 'RJ' WHEN state = 'SP' THEN 'SP' ELSE 'Other states' END AS region,
    CASE WHEN purchase_month IN ('2017-11','2018-02','2018-03') THEN 'Peak' ELSE 'Other months' END AS period,
    COUNT(*)                                              AS delivered_orders,
    SUM(is_late)                                          AS late_orders,
    CAST(100.0 * SUM(is_late) / COUNT(*) AS DECIMAL(5,2)) AS late_pct
FROM (
    SELECT
        c.customer_state                              AS state,
        FORMAT(o.order_purchase_timestamp, 'yyyy-MM') AS purchase_month,
        CASE WHEN CAST(o.order_delivered_customer_date AS DATE)
                > CAST(o.order_estimated_delivery_date AS DATE) THEN 1 ELSE 0 END AS is_late
    FROM orders AS o
    JOIN customers AS c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
) AS t
GROUP BY CASE WHEN state = 'RJ' THEN 'RJ' WHEN state = 'SP' THEN 'SP' ELSE 'Other states' END,
         CASE WHEN purchase_month IN ('2017-11','2018-02','2018-03') THEN 'Peak' ELSE 'Other months' END
ORDER BY region, period;
-- Result: Rio 31.22% late in the peak months vs 6.62% outside them;
--         Sao Paulo 7.94% vs 3.58%; all other states 16.92% vs 4.69%.

--Q15 Stars by delivery speed, late and on-time together
--    This is the plain four-band figure quoted in the report.
SELECT
    CASE WHEN delivery_days <= 7  THEN '1: 0-7'
         WHEN delivery_days <= 14 THEN '2: 8-14'
         WHEN delivery_days <= 21 THEN '3: 15-21'
         ELSE '4: 22+' END                                 AS speed_band,
    COUNT(DISTINCT order_id)                               AS orders,
    CAST(AVG(CAST(review_score AS FLOAT)) AS DECIMAL(4,2)) AS avg_stars
FROM (
    SELECT
        o.order_id,
        DATEDIFF(day, o.order_purchase_timestamp, o.order_delivered_customer_date) AS delivery_days,
        r.review_score
    FROM orders AS o
    JOIN order_reviews AS r ON r.order_id = o.order_id
    WHERE o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
) AS t
GROUP BY
    CASE WHEN delivery_days <= 7  THEN '1: 0-7'
         WHEN delivery_days <= 14 THEN '2: 8-14'
         WHEN delivery_days <= 21 THEN '3: 15-21'
         ELSE '4: 22+' END
ORDER BY speed_band;
-- Result: 4.41 / 4.30 / 4.12 / 3.06 stars

--Q16 Every state, with no minimum order count, sorted by how long delivery takes
--    Q8 needs 100+ orders, which hides the small northern states.  This one keeps them.
SELECT
    state,
    COUNT(*)                                                 AS delivered_orders,
    CAST(AVG(CAST(delivery_days AS FLOAT)) AS DECIMAL(10,2)) AS avg_delivery_days,
    SUM(is_late)                                             AS late_orders,
    CAST(100.0 * SUM(is_late) / COUNT(*) AS DECIMAL(5,2))    AS late_pct
FROM (
    SELECT
        c.customer_state AS state,
        DATEDIFF(day, o.order_purchase_timestamp, o.order_delivered_customer_date) AS delivery_days,
        CASE WHEN CAST(o.order_delivered_customer_date AS DATE)
                > CAST(o.order_estimated_delivery_date AS DATE) THEN 1 ELSE 0 END AS is_late
    FROM orders AS o
    JOIN customers AS c ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
) AS t
GROUP BY state
ORDER BY avg_delivery_days DESC;
-- Result: slowest are Roraima 29.34 days (41 orders) and Amapa 27.18 (67);
--         highest late rates are Alagoas 21.41% and Maranhao 17.43%.

--Q17 Repeat rate by the stars the customer gave their first order
--    one_review keeps one score per order, because a few orders have two.
WITH one_review AS (
    SELECT order_id, MAX(review_score) AS review_score
    FROM order_reviews
    GROUP BY order_id
),
first_order AS (
    SELECT
        o.order_id,
        o.order_status,
        o.order_delivered_customer_date,
        ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id
                           ORDER BY o.order_purchase_timestamp, o.order_id) AS seq,
        COUNT(*)     OVER (PARTITION BY c.customer_unique_id) AS total_orders
    FROM orders AS o
    JOIN customers AS c ON c.customer_id = o.customer_id
)
SELECT
    v.review_score,
    COUNT(*)                                            AS customers,
    SUM(CASE WHEN f.total_orders > 1 THEN 1 ELSE 0 END) AS came_back,
    CAST(100.0 * SUM(CASE WHEN f.total_orders > 1 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS repeat_pct
FROM first_order AS f
JOIN one_review AS v ON v.order_id = f.order_id
WHERE f.seq = 1
  AND f.order_status = 'delivered' AND f.order_delivered_customer_date IS NOT NULL
GROUP BY v.review_score
ORDER BY v.review_score;
-- Result: 1 star 2.98%, 2 star 2.83%, 3 star 2.89%, 4 star 2.80%, 5 star 3.24%
--         The stars a customer gives barely change whether they come back.
