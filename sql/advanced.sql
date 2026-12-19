SET search_path TO olist_analysis, public;

-- One row per delivered item. Keep payment and review events separate.
CREATE OR REPLACE TEMP VIEW delivered_items AS
SELECT o.order_id, o.order_purchase_timestamp::date AS purchased,
       o.order_delivered_customer_date::date AS arrived,
       o.order_estimated_delivery_date::date AS due,
       c.customer_unique_id AS buyer, c.customer_state AS state,
       i.seller_id, i.price::numeric AS price, i.freight_value::numeric AS freight,
       COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category
FROM orders o
JOIN customers c USING (customer_id)
JOIN order_items i USING (order_id)
LEFT JOIN products p USING (product_id)
LEFT JOIN category_translation t USING (product_category_name)
WHERE o.order_status = 'delivered';

-- 1. Headline measures
SELECT COUNT(DISTINCT order_id) AS orders, COUNT(DISTINCT buyer) AS buyers,
       COUNT(*) AS units, ROUND(SUM(price),2) AS revenue, ROUND(SUM(freight),2) AS freight,
       ROUND(SUM(price)/NULLIF(COUNT(DISTINCT order_id),0),2) AS avg_order_value
FROM delivered_items;

-- 2. Compare adjacent calendar months only
WITH monthly AS (
    SELECT DATE_TRUNC('month', purchased) AS month, SUM(price) AS revenue
    FROM delivered_items GROUP BY 1
)
SELECT m.month, m.revenue, p.revenue AS prior_revenue,
       ROUND(100*(m.revenue-p.revenue)/NULLIF(p.revenue,0),2) AS growth_pct
FROM monthly m LEFT JOIN monthly p ON p.month = m.month - INTERVAL '1 month'
ORDER BY m.month;

-- 3. Category contribution
SELECT category, COUNT(*) AS units, SUM(price) AS revenue,
       ROUND(100*SUM(price)/SUM(SUM(price)) OVER (),2) AS share_pct
FROM delivered_items GROUP BY category ORDER BY revenue DESC LIMIT 10;

-- 4. State contribution
SELECT state, COUNT(DISTINCT order_id) AS orders, SUM(price) AS revenue,
       ROUND(100*SUM(price)/SUM(SUM(price)) OVER (),2) AS share_pct
FROM delivered_items GROUP BY state ORDER BY revenue DESC;

-- 5. Repeat purchases in the observed window
WITH buyers AS (
    SELECT buyer, COUNT(DISTINCT order_id) AS purchases, SUM(price) AS spent
    FROM delivered_items GROUP BY buyer
)
SELECT CASE WHEN purchases>1 THEN 'Repeat' ELSE 'One-time' END AS segment,
       COUNT(*) AS buyers, SUM(spent) AS revenue, ROUND(AVG(spent),2) AS average_spend
FROM buyers GROUP BY 1;

-- 6. Payment mix
SELECT payment_type, COUNT(*) AS transactions, COUNT(DISTINCT order_id) AS orders,
       ROUND(SUM(payment_value::numeric),2) AS amount,
       ROUND(100*SUM(payment_value::numeric)/SUM(SUM(payment_value::numeric)) OVER (),2) AS share_pct
FROM payments JOIN orders USING (order_id)
WHERE order_status = 'delivered' GROUP BY payment_type ORDER BY amount DESC;

-- 7. Delivery timing
CREATE OR REPLACE TEMP VIEW timed_orders AS
SELECT DISTINCT order_id, arrived-purchased AS days,
       CASE WHEN arrived<due THEN 'Early' WHEN arrived=due THEN 'On time' ELSE 'Late' END AS timing
FROM delivered_items WHERE arrived IS NOT NULL AND due IS NOT NULL;

SELECT timing, COUNT(*) AS orders, ROUND(AVG(days),2) AS avg_days,
       ROUND(100*COUNT(*)/SUM(COUNT(*)) OVER (),2) AS share_pct
FROM timed_orders GROUP BY timing;

-- 8. Satisfaction among reviewed orders
WITH ratings AS (
    SELECT order_id, AVG(review_score::numeric) AS score
    FROM reviews WHERE review_score BETWEEN 1 AND 5 GROUP BY order_id
)
SELECT timing, COUNT(*) AS reviewed_orders, ROUND(AVG(score),2) AS average_score,
       ROUND(100.0*COUNT(*) FILTER (WHERE score>=4)/COUNT(*),2) AS positive_pct
FROM timed_orders JOIN ratings USING (order_id) GROUP BY timing;

-- 9. Seller revenue
SELECT seller_id, COUNT(DISTINCT order_id) AS orders, COUNT(*) AS units, SUM(price) AS revenue
FROM delivered_items GROUP BY seller_id ORDER BY revenue DESC LIMIT 10;

-- 10. Revenue concentration
WITH sellers_ranked AS (
    SELECT seller_id, SUM(price) AS revenue,
           ROW_NUMBER() OVER (ORDER BY SUM(price) DESC, seller_id) AS position,
           COUNT(*) OVER () AS n,
           SUM(SUM(price)) OVER (ORDER BY SUM(price) DESC, seller_id) AS running,
           SUM(SUM(price)) OVER () AS total
    FROM delivered_items GROUP BY seller_id
)
SELECT MAX(n) AS sellers, MIN(position) FILTER (WHERE running>=0.80*total) AS sellers_to_80_pct,
       ROUND(100*SUM(revenue) FILTER (WHERE position<=CEIL(n*0.20))/MAX(total),2) AS top_20_share_pct
FROM sellers_ranked;
