-- EXPLORATORY QUERIES

-- 1. Total orders, unique customers, total product GMV 
/* Use customer_unique_id to count unique customers 
since customer_id is unique per order, not customer.*/
SELECT
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT c.customer_unique_id) AS total_unique_customers,
    ROUND(SUM(oi.price)::NUMERIC, 2) AS total_product_gmv
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN order_items oi ON o.order_id = oi.order_id;

-- 2. Average product value per order
-- only uses item prices, not shipping or other fees.
SELECT ROUND(AVG(order_total)::NUMERIC, 2) AS avg_order_value
FROM (
    SELECT order_id, SUM(price) AS order_total
    FROM order_items
    GROUP BY order_id
) sub;

-- 3. Order count by customer state
-- shows which Brazilian states have the most orders
SELECT c.customer_state, COUNT(DISTINCT o.order_id) AS order_count
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
GROUP BY c.customer_state
ORDER BY order_count DESC
LIMIT 10;

-- RFM ANALYSIS
-- only delivered orders are used because cancelled and unavailable
-- orders should not count as completed customer purchases.

-- 4. Check the order-frequency distribution before segmentation.
-- This shows how many customers ordered once, twice, three times, etc.
WITH rfm_base AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS frequency
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    JOIN order_items oi
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT
    frequency,
    COUNT(*) AS num_customers
FROM rfm_base
GROUP BY frequency
ORDER BY frequency;


-- 5. RFM customer-segment summary

WITH rfm_base AS (
    SELECT
        c.customer_unique_id,

        EXTRACT(
            DAY FROM (
                (
                    SELECT MAX(order_purchase_timestamp)
                    FROM orders
                    WHERE order_status = 'delivered'
                ) - MAX(o.order_purchase_timestamp)
            )
        ) AS recency,

        COUNT(DISTINCT o.order_id) AS frequency,

        ROUND(SUM(oi.price)::NUMERIC, 2) AS monetary

    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    JOIN order_items oi
        ON o.order_id = oi.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY c.customer_unique_id
),

rfm_scored AS (
    SELECT
        *,

        -- 1 = least recent, 5 = most recent
        NTILE(5) OVER (ORDER BY recency DESC) AS r_score,

        -- one order = 1, two orders = 3, three or more orders = 5.
        CASE
            WHEN frequency = 1 THEN 1
            WHEN frequency = 2 THEN 3
            WHEN frequency >= 3 THEN 5
        END AS f_score,

        -- 1 = lowest spend, 5 = highest spend
        NTILE(5) OVER (ORDER BY monetary ASC) AS m_score

    FROM rfm_base
),

rfm_segmented AS (
    SELECT
        *,
        CASE
            -- recent, frequenct, high spending repeat customers
            WHEN r_score >= 4
                AND f_score >= 4
                AND m_score >= 4
                THEN 'Champions'

            -- previously active, higher spending repeat customers who are no longer recent
            WHEN r_score <= 2
                AND f_score >= 3
                AND m_score >= 3
                THEN 'At Risk'

            -- recent customers with one delivered order 
            WHEN r_score >= 4
                AND f_score = 1
                THEN 'New Customers'

            -- recent repeat customers 
            WHEN r_score >= 3
                AND f_score >= 3
                THEN 'Loyal Customers'

            -- high spenders who didn't meet earlier segment criteria
            WHEN m_score >= 4
                THEN 'Big Spenders'

            -- remaining low-engagement customers who didn't meet earlier segment criteria
            ELSE 'Low Engagement'
        END AS segment
    FROM rfm_scored
)

SELECT
    segment,
    COUNT(*) AS num_customers,
    ROUND(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER (),
        1
    ) AS pct_of_customers,
    ROUND(SUM(monetary), 2) AS total_product_gmv,
    ROUND(
        100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (),
        1
    ) AS pct_of_product_gmv
FROM rfm_segmented
GROUP BY segment
ORDER BY total_product_gmv DESC;

