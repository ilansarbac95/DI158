-- Mini-project 1: Brazilian E-commerce (Olist) | Ilan Sarbac
-- SQL queries used in brazilian_ecommerce_sql.ipynb (SQLite).
-- distance_km(lat1, lng1, lat2, lng2) in Query 9 is a haversine function
-- registered from Python in the notebook.


-- ======================================================================
-- Query 1: Orders purchased in January 2018 with a review score of 5
-- ======================================================================
SELECT COUNT(DISTINCT o.order_id)                                       AS orders_jan_2018,
       COUNT(DISTINCT r.order_id)                                       AS reviewed_orders,
       COUNT(DISTINCT CASE WHEN r.review_score = 5 THEN o.order_id END) AS five_star_orders,
       ROUND(100.0 * COUNT(DISTINCT CASE WHEN r.review_score = 5 THEN o.order_id END)
             / COUNT(DISTINCT o.order_id), 2)                           AS pct_of_orders,
       ROUND(100.0 * COUNT(DISTINCT CASE WHEN r.review_score = 5 THEN o.order_id END)
             / COUNT(DISTINCT r.order_id), 2)                           AS pct_of_reviewed
FROM olist_orders o
LEFT JOIN olist_order_reviews r ON r.order_id = o.order_id
WHERE strftime('%Y-%m', o.order_purchase_timestamp) = '2018-01';


-- ======================================================================
-- Query 2: Customer purchase trend year-on-year
-- ======================================================================
WITH yearly AS (
    SELECT strftime('%Y', o.order_purchase_timestamp) AS year,
           COUNT(DISTINCT o.order_id)                 AS orders,
           COUNT(DISTINCT c.customer_unique_id)       AS customers
    FROM olist_orders o
    JOIN olist_customers c ON c.customer_id = o.customer_id
    GROUP BY year
)
SELECT *, ROUND(100.0 * (orders - LAG(orders) OVER (ORDER BY year))
                / LAG(orders) OVER (ORDER BY year), 1) AS orders_growth_pct
FROM yearly;

SELECT strftime('%Y', o.order_purchase_timestamp) AS year,
       COUNT(DISTINCT o.order_id)                 AS orders_jan_to_aug,
       COUNT(DISTINCT c.customer_unique_id)       AS customers_jan_to_aug
FROM olist_orders o
JOIN olist_customers c ON c.customer_id = o.customer_id
WHERE strftime('%Y', o.order_purchase_timestamp) IN ('2017', '2018')
  AND strftime('%m', o.order_purchase_timestamp) <= '08'
GROUP BY year;

SELECT strftime('%Y-%m', order_purchase_timestamp) AS month, COUNT(*) AS orders
FROM olist_orders GROUP BY month ORDER BY month;


-- ======================================================================
-- Query 3: Average order value of customers
-- ======================================================================
WITH order_values AS (
    SELECT o.order_id, c.customer_unique_id, SUM(i.price + i.freight_value) AS order_value
    FROM olist_orders o
    JOIN olist_customers c   ON c.customer_id = o.customer_id
    JOIN olist_order_items i ON i.order_id = o.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY o.order_id, c.customer_unique_id
),
per_customer AS (
    SELECT customer_unique_id, COUNT(*) AS orders,
           AVG(order_value) AS avg_order_value, SUM(order_value) AS total_spent
    FROM order_values
    GROUP BY customer_unique_id
)
SELECT COUNT(*) AS orders, AVG(order_value) AS avg_order_value FROM order_values;

WITH order_values AS (
    SELECT o.order_id, c.customer_unique_id, SUM(i.price + i.freight_value) AS order_value
    FROM olist_orders o
    JOIN olist_customers c   ON c.customer_id = o.customer_id
    JOIN olist_order_items i ON i.order_id = o.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY o.order_id, c.customer_unique_id
),
per_customer AS (
    SELECT customer_unique_id, COUNT(*) AS orders,
           AVG(order_value) AS avg_order_value, SUM(order_value) AS total_spent
    FROM order_values
    GROUP BY customer_unique_id
)

SELECT CASE WHEN orders = 1 THEN 'one order' ELSE 'two or more' END AS customer_type,
       COUNT(*)                                             AS customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)   AS pct_customers,
       SUM(total_spent) / SUM(orders)                       AS avg_order_value,
       AVG(total_spent)                                     AS avg_total_spent
FROM per_customer
GROUP BY customer_type;

WITH order_values AS (
    SELECT o.order_id, c.customer_unique_id, SUM(i.price + i.freight_value) AS order_value
    FROM olist_orders o
    JOIN olist_customers c   ON c.customer_id = o.customer_id
    JOIN olist_order_items i ON i.order_id = o.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY o.order_id, c.customer_unique_id
),
per_customer AS (
    SELECT customer_unique_id, COUNT(*) AS orders,
           AVG(order_value) AS avg_order_value, SUM(order_value) AS total_spent
    FROM order_values
    GROUP BY customer_unique_id
)
SELECT * FROM per_customer ORDER BY avg_order_value DESC LIMIT 10;


-- ======================================================================
-- Query 4: Top 5 cities by revenue, 2016 to 2018
-- ======================================================================
SELECT c.customer_city, c.customer_state,
       COUNT(DISTINCT o.order_id)     AS orders,
       SUM(i.price + i.freight_value) AS revenue
FROM olist_orders o
JOIN olist_customers c   ON c.customer_id = o.customer_id
JOIN olist_order_items i ON i.order_id = o.order_id
WHERE strftime('%Y', o.order_purchase_timestamp) BETWEEN '2016' AND '2018'
  AND o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY c.customer_city, c.customer_state
ORDER BY revenue DESC
LIMIT 5;


-- ======================================================================
-- Query 5: Revenue by state, 2016 to 2018
-- ======================================================================
SELECT c.customer_state AS state,
       SUM(CASE WHEN strftime('%Y', o.order_purchase_timestamp) = '2016'
                THEN i.price + i.freight_value ELSE 0 END) AS revenue_2016,
       SUM(CASE WHEN strftime('%Y', o.order_purchase_timestamp) = '2017'
                THEN i.price + i.freight_value ELSE 0 END) AS revenue_2017,
       SUM(CASE WHEN strftime('%Y', o.order_purchase_timestamp) = '2018'
                THEN i.price + i.freight_value ELSE 0 END) AS revenue_2018,
       SUM(i.price + i.freight_value)                      AS revenue_total,
       100.0 * SUM(i.price + i.freight_value)
             / SUM(SUM(i.price + i.freight_value)) OVER () AS pct_of_total
FROM olist_orders o
JOIN olist_customers c   ON c.customer_id = o.customer_id
JOIN olist_order_items i ON i.order_id = o.order_id
WHERE strftime('%Y', o.order_purchase_timestamp) BETWEEN '2016' AND '2018'
  AND o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY c.customer_state
ORDER BY revenue_total DESC;


-- ======================================================================
-- Query 6: Top successful sellers
-- ======================================================================
WITH sales AS (
    SELECT i.seller_id,
           COUNT(*)                             AS goods_sold,
           SUM(i.price + i.freight_value)       AS revenue,
           COUNT(DISTINCT c.customer_unique_id) AS customers
    FROM olist_order_items i
    JOIN olist_orders o    ON o.order_id = i.order_id
    JOIN olist_customers c ON c.customer_id = o.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY i.seller_id
),
seller_orders AS (SELECT DISTINCT seller_id, order_id FROM olist_order_items),
ratings AS (
    SELECT s.seller_id,
           COUNT(*)                                            AS reviews,
           SUM(r.review_score = 5)                             AS five_star_reviews,
           ROUND(100.0 * SUM(r.review_score = 5) / COUNT(*), 1) AS pct_five_star,
           ROUND(AVG(r.review_score), 2)                       AS avg_score
    FROM seller_orders s
    JOIN olist_order_reviews r ON r.order_id = s.order_id
    GROUP BY s.seller_id
)
SELECT sales.*, reviews, five_star_reviews, pct_five_star, avg_score
FROM sales LEFT JOIN ratings USING (seller_id)
ORDER BY goods_sold DESC LIMIT 5;

WITH sales AS (
    SELECT i.seller_id,
           COUNT(*)                             AS goods_sold,
           SUM(i.price + i.freight_value)       AS revenue,
           COUNT(DISTINCT c.customer_unique_id) AS customers
    FROM olist_order_items i
    JOIN olist_orders o    ON o.order_id = i.order_id
    JOIN olist_customers c ON c.customer_id = o.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY i.seller_id
),
seller_orders AS (SELECT DISTINCT seller_id, order_id FROM olist_order_items),
ratings AS (
    SELECT s.seller_id,
           COUNT(*)                                            AS reviews,
           SUM(r.review_score = 5)                             AS five_star_reviews,
           ROUND(100.0 * SUM(r.review_score = 5) / COUNT(*), 1) AS pct_five_star,
           ROUND(AVG(r.review_score), 2)                       AS avg_score
    FROM seller_orders s
    JOIN olist_order_reviews r ON r.order_id = s.order_id
    GROUP BY s.seller_id
)
SELECT sales.*, reviews, five_star_reviews, pct_five_star, avg_score
FROM sales LEFT JOIN ratings USING (seller_id)
ORDER BY revenue DESC LIMIT 5;

WITH sales AS (
    SELECT i.seller_id,
           COUNT(*)                             AS goods_sold,
           SUM(i.price + i.freight_value)       AS revenue,
           COUNT(DISTINCT c.customer_unique_id) AS customers
    FROM olist_order_items i
    JOIN olist_orders o    ON o.order_id = i.order_id
    JOIN olist_customers c ON c.customer_id = o.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY i.seller_id
),
seller_orders AS (SELECT DISTINCT seller_id, order_id FROM olist_order_items),
ratings AS (
    SELECT s.seller_id,
           COUNT(*)                                            AS reviews,
           SUM(r.review_score = 5)                             AS five_star_reviews,
           ROUND(100.0 * SUM(r.review_score = 5) / COUNT(*), 1) AS pct_five_star,
           ROUND(AVG(r.review_score), 2)                       AS avg_score
    FROM seller_orders s
    JOIN olist_order_reviews r ON r.order_id = s.order_id
    GROUP BY s.seller_id
)
SELECT sales.*, reviews, five_star_reviews, pct_five_star, avg_score
FROM sales LEFT JOIN ratings USING (seller_id)
ORDER BY customers DESC LIMIT 5;

WITH sales AS (
    SELECT i.seller_id,
           COUNT(*)                             AS goods_sold,
           SUM(i.price + i.freight_value)       AS revenue,
           COUNT(DISTINCT c.customer_unique_id) AS customers
    FROM olist_order_items i
    JOIN olist_orders o    ON o.order_id = i.order_id
    JOIN olist_customers c ON c.customer_id = o.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY i.seller_id
),
seller_orders AS (SELECT DISTINCT seller_id, order_id FROM olist_order_items),
ratings AS (
    SELECT s.seller_id,
           COUNT(*)                                            AS reviews,
           SUM(r.review_score = 5)                             AS five_star_reviews,
           ROUND(100.0 * SUM(r.review_score = 5) / COUNT(*), 1) AS pct_five_star,
           ROUND(AVG(r.review_score), 2)                       AS avg_score
    FROM seller_orders s
    JOIN olist_order_reviews r ON r.order_id = s.order_id
    GROUP BY s.seller_id
)
SELECT sales.*, reviews, five_star_reviews, pct_five_star, avg_score
FROM sales LEFT JOIN ratings USING (seller_id)
ORDER BY five_star_reviews DESC LIMIT 5;

WITH sales AS (
    SELECT i.seller_id,
           COUNT(*)                             AS goods_sold,
           SUM(i.price + i.freight_value)       AS revenue,
           COUNT(DISTINCT c.customer_unique_id) AS customers
    FROM olist_order_items i
    JOIN olist_orders o    ON o.order_id = i.order_id
    JOIN olist_customers c ON c.customer_id = o.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY i.seller_id
),
seller_orders AS (SELECT DISTINCT seller_id, order_id FROM olist_order_items),
ratings AS (
    SELECT s.seller_id,
           COUNT(*)                                            AS reviews,
           SUM(r.review_score = 5)                             AS five_star_reviews,
           ROUND(100.0 * SUM(r.review_score = 5) / COUNT(*), 1) AS pct_five_star,
           ROUND(AVG(r.review_score), 2)                       AS avg_score
    FROM seller_orders s
    JOIN olist_order_reviews r ON r.order_id = s.order_id
    GROUP BY s.seller_id
)
SELECT sales.*, reviews, five_star_reviews, pct_five_star, avg_score
FROM sales LEFT JOIN ratings USING (seller_id)
WHERE reviews >= 50 ORDER BY pct_five_star DESC LIMIT 5;


-- ======================================================================
-- Query 7: Delivery success rate by state
-- ======================================================================
SELECT c.customer_state AS state,
       COUNT(*)                                                     AS orders,
       ROUND(100.0 * SUM(o.order_status = 'delivered') / COUNT(*), 2) AS delivered_pct,
       ROUND(100.0 * SUM(CASE WHEN o.order_status = 'delivered'
                               AND date(o.order_delivered_customer_date)
                                   <= date(o.order_estimated_delivery_date) THEN 1 ELSE 0 END)
             / SUM(CASE WHEN o.order_status = 'delivered'
                         AND o.order_delivered_customer_date IS NOT NULL THEN 1 ELSE 0 END), 2)
                                                                    AS on_time_pct,
       ROUND(AVG(CASE WHEN o.order_status = 'delivered'
                      THEN julianday(o.order_delivered_customer_date)
                           - julianday(o.order_purchase_timestamp) END), 1) AS avg_days
FROM olist_orders o
JOIN olist_customers c ON c.customer_id = o.customer_id
GROUP BY c.customer_state
ORDER BY on_time_pct DESC;


-- ======================================================================
-- Query 8: Preferred form of payment by product category
-- ======================================================================
WITH order_category AS (
    SELECT DISTINCT i.order_id,
           COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category
    FROM olist_order_items i
    JOIN olist_products p ON p.product_id = i.product_id
    LEFT JOIN product_category_name_translation t
           ON t.product_category_name = p.product_category_name
),
order_payment AS (
    SELECT DISTINCT order_id, payment_type
    FROM olist_order_payments WHERE payment_type <> 'not_defined'
),
counts AS (
    SELECT category, payment_type, COUNT(*) AS orders
    FROM order_category JOIN order_payment USING (order_id)
    GROUP BY category, payment_type
),
ranked AS (
    SELECT category, payment_type, orders,
           ROUND(100.0 * orders / SUM(orders) OVER (PARTITION BY category), 1) AS pct,
           RANK() OVER (PARTITION BY category ORDER BY orders DESC)            AS position,
           SUM(orders) OVER (PARTITION BY category)                            AS category_orders
    FROM counts
)
SELECT category, payment_type AS preferred, orders, pct FROM ranked WHERE position = 1 ORDER BY category_orders DESC;

WITH order_category AS (
    SELECT DISTINCT i.order_id,
           COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category
    FROM olist_order_items i
    JOIN olist_products p ON p.product_id = i.product_id
    LEFT JOIN product_category_name_translation t
           ON t.product_category_name = p.product_category_name
),
order_payment AS (
    SELECT DISTINCT order_id, payment_type
    FROM olist_order_payments WHERE payment_type <> 'not_defined'
),
counts AS (
    SELECT category, payment_type, COUNT(*) AS orders
    FROM order_category JOIN order_payment USING (order_id)
    GROUP BY category, payment_type
),
ranked AS (
    SELECT category, payment_type, orders,
           ROUND(100.0 * orders / SUM(orders) OVER (PARTITION BY category), 1) AS pct,
           RANK() OVER (PARTITION BY category ORDER BY orders DESC)            AS position,
           SUM(orders) OVER (PARTITION BY category)                            AS category_orders
    FROM counts
)
SELECT payment_type, COUNT(*) AS categories FROM ranked WHERE position = 2 GROUP BY payment_type;


-- ======================================================================
-- Query 9: Distance between cities
-- ======================================================================
WITH city AS (
    SELECT geolocation_city AS city, geolocation_state AS state,
           AVG(geolocation_lat) AS lat, AVG(geolocation_lng) AS lng
    FROM olist_geolocation
    GROUP BY geolocation_city, geolocation_state
),
routes AS (
    SELECT s.seller_city, s.seller_state, c.customer_city, c.customer_state,
           COUNT(DISTINCT o.order_id) AS orders
    FROM olist_orders o
    JOIN olist_customers c   ON c.customer_id = o.customer_id
    JOIN olist_order_items i ON i.order_id = o.order_id
    JOIN olist_sellers s     ON s.seller_id = i.seller_id
    GROUP BY s.seller_city, s.seller_state, c.customer_city, c.customer_state
)
SELECT r.*, distance_km(a.lat, a.lng, b.lat, b.lng) AS distance_km
FROM routes r
LEFT JOIN city a ON a.city = r.seller_city   AND a.state = r.seller_state
LEFT JOIN city b ON b.city = r.customer_city AND b.state = r.customer_state;
