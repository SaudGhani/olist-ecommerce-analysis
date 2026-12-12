-- Delivery performance and customer satisfaction analysis.
-- Compares review outcomes for orders delivered on time vs late.

WITH order_reviews_summary AS (
    SELECT
        order_id,
        AVG(review_score) AS review_score
    FROM order_reviews
    GROUP BY order_id
),

delivered_orders AS (
    SELECT
        o.order_id,
        o.order_purchase_timestamp,
        o.order_delivered_customer_date,
        o.order_estimated_delivery_date,
        r.review_score,

        CASE
            WHEN o.order_delivered_customer_date
                 <= o.order_estimated_delivery_date
                THEN 'On time or early'
            ELSE 'Late'
        END AS delivery_status,

        (
            o.order_delivered_customer_date::date
            - o.order_purchase_timestamp::date
        ) AS delivery_days

    FROM orders o
    LEFT JOIN order_reviews_summary r
        ON o.order_id = r.order_id
    WHERE
        o.order_status = 'delivered'
        AND o.order_delivered_customer_date IS NOT NULL
        AND o.order_estimated_delivery_date IS NOT NULL
)

SELECT
    delivery_status,
    COUNT(*) AS delivered_orders,
    ROUND(AVG(delivery_days), 1) AS avg_delivery_days,
    ROUND(AVG(review_score), 2) AS avg_review_score,

    ROUND(
        100.0 * COUNT(*) FILTER (WHERE review_score <= 2)
        / NULLIF(COUNT(review_score), 0),
        1
    ) AS low_review_rate_pct

FROM delivered_orders
GROUP BY delivery_status
ORDER BY delivery_status;