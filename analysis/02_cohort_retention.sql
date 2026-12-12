-- Cohort retention analysis
-- Groups customers by their first delivered-purchase month,
-- then measures whether they return in later months.

WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        DATE_TRUNC('month', o.order_purchase_timestamp)::date AS order_month,
        MIN(
            DATE_TRUNC('month', o.order_purchase_timestamp)::date
        ) OVER (
            PARTITION BY c.customer_unique_id
        ) AS cohort_month
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
),

cohort_activity AS (
    SELECT DISTINCT
        customer_unique_id,
        cohort_month,
        order_month,
        (
            EXTRACT(YEAR FROM order_month) * 12
            + EXTRACT(MONTH FROM order_month)
        ) - (
            EXTRACT(YEAR FROM cohort_month) * 12
            + EXTRACT(MONTH FROM cohort_month)
        ) AS months_since_first_purchase
    FROM customer_orders
),

cohort_sizes AS (
    SELECT
        cohort_month,
        COUNT(DISTINCT customer_unique_id) AS cohort_size
    FROM cohort_activity
    WHERE months_since_first_purchase = 0
    GROUP BY cohort_month
)

SELECT
    ca.cohort_month,
    ca.months_since_first_purchase,
    cs.cohort_size,
    COUNT(DISTINCT ca.customer_unique_id) AS returning_customers,
    ROUND(
        100.0 * COUNT(DISTINCT ca.customer_unique_id) / cs.cohort_size,
        1
    ) AS retention_rate_pct
FROM cohort_activity ca
JOIN cohort_sizes cs
    ON ca.cohort_month = cs.cohort_month
GROUP BY
    ca.cohort_month,
    ca.months_since_first_purchase,
    cs.cohort_size
ORDER BY
    ca.cohort_month,
    ca.months_since_first_purchase;