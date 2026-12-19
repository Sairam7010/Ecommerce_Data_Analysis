-- For the optional notebook export. Falls back to public for existing installations.
SET search_path TO olist_analysis, public;
SELECT
    COUNT(*) AS total_orders,
    COUNT(DISTINCT c.customer_unique_id) AS total_customers
FROM orders o LEFT JOIN customers c ON o.customer_id = c.customer_id;

SELECT
    order_status,
    COUNT(*) AS total_orders,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(),
        2
    ) AS percentage
FROM orders
GROUP BY order_status
ORDER BY total_orders DESC;

SELECT
    ROUND(SUM(oi.price)::numeric, 2) AS total_revenue,
    ROUND(SUM(oi.freight_value)::numeric, 2) AS total_freight
FROM order_items oi
JOIN orders o
    ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered';

SELECT
    TO_CHAR(
        DATE_TRUNC('month', o.order_purchase_timestamp),
        'YYYY-MM'
    ) AS sales_month,

    COUNT(DISTINCT o.order_id) AS total_orders,

    ROUND(SUM(oi.price)::numeric, 2) AS monthly_revenue

FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id

WHERE o.order_status = 'delivered'

GROUP BY DATE_TRUNC('month', o.order_purchase_timestamp)

ORDER BY DATE_TRUNC('month', o.order_purchase_timestamp);

SELECT
    p.product_id,
    COALESCE(
        t.product_category_name_english,
        p.product_category_name,
        'Unknown'
    ) AS category,
    COUNT(oi.order_item_id) AS units_sold,
    ROUND(SUM(oi.price)::numeric, 2) AS revenue

FROM order_items oi

JOIN orders o
    ON oi.order_id = o.order_id

JOIN products p
    ON oi.product_id = p.product_id

LEFT JOIN category_translation t
    ON p.product_category_name = t.product_category_name

WHERE o.order_status = 'delivered'

GROUP BY p.product_id, category

ORDER BY units_sold DESC

LIMIT 10;

SELECT
    c.customer_unique_id,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(oi.price)::numeric, 2) AS total_spent

FROM customers c

JOIN orders o
    ON c.customer_id = o.customer_id

JOIN order_items oi
    ON o.order_id = oi.order_id

WHERE o.order_status = 'delivered'

GROUP BY c.customer_unique_id

ORDER BY total_spent DESC

LIMIT 10;


SELECT
    payment_type,
    COUNT(*) AS total_transactions,
    ROUND(SUM(payment_value)::numeric, 2) AS total_payment

FROM payments

GROUP BY payment_type

ORDER BY total_payment DESC;

SELECT
    COUNT(*) AS total_delivered_orders,

    COUNT(*) FILTER (
        WHERE order_delivered_customer_date::date
              <= order_estimated_delivery_date::date
    ) AS on_time_deliveries,

    COUNT(*) FILTER (
        WHERE order_delivered_customer_date::date
              > order_estimated_delivery_date::date
    ) AS delayed_deliveries

FROM orders

WHERE order_status = 'delivered' AND order_estimated_delivery_date IS NOT NULL
AND order_delivered_customer_date IS NOT NULL;