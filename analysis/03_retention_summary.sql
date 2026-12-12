-- Retention summary by first-purchase cohort.
-- Only includes cohorts with at least 100 customers and
-- enough time in the dataset to observe six months of activity.

WITH dataset_dates AS (
    SELECT
        DATE_TRUNC('month', MAX(order_purchase_timestamp))::date AS latest_order_month
    FROM orders
    WHERE order_status = 'delivered'
),

customer_orders AS (
    SELECT DISTINCT
        c.customer_unique_id,
        DATE_TRUNC('month', o.order_purchase_timestamp)::date AS order_month,
        MIN(DATE_TRUNC('month', o.order_purchase_timestamp)::date)
            OVER (PARTITION BY c.customer_unique_id) AS cohort_month
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
),

cohort_sizes AS (
    SELECT
        cohort_month,
        COUNT(DISTINCT customer_unique_id) AS cohort_size
    FROM customer_orders
    GROUP BY cohort_month
)

SELECT
    co.cohort_month,
    cs.cohort_size,

    ROUND(
        100.0 * COUNT(DISTINCT co.customer_unique_id)
        FILTER (
            WHERE co.order_month = co.cohort_month + INTERVAL '1 month'
        ) / cs.cohort_size,
        1
    ) AS month_1_retention_pct,

    ROUND(
        100.0 * COUNT(DISTINCT co.customer_unique_id)
        FILTER (
            WHERE co.order_month = co.cohort_month + INTERVAL '3 months'
        ) / cs.cohort_size,
        1
    ) AS month_3_retention_pct,

    ROUND(
        100.0 * COUNT(DISTINCT co.customer_unique_id)
        FILTER (
            WHERE co.order_month = co.cohort_month + INTERVAL '6 months'
        ) / cs.cohort_size,
        1
    ) AS month_6_retention_pct

FROM customer_orders co
JOIN cohort_sizes cs
    ON co.cohort_month = cs.cohort_month
CROSS JOIN dataset_dates dd

WHERE
    cs.cohort_size >= 100
    AND co.cohort_month <= dd.latest_order_month - INTERVAL '6 months'

GROUP BY
    co.cohort_month,
    cs.cohort_size

ORDER BY co.cohort_month;