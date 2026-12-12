# Import the libraries used by the dashboard.
import os

import pandas as pd
import plotly.express as px
import psycopg2
import streamlit as st
from dotenv import load_dotenv


# Load database settings from the local .env file.
# The .env file should contain: DB_PASSWORD=your_postgres_password
load_dotenv()


# Set basic Streamlit page settings before showing any dashboard content.
st.set_page_config(
    page_title="Olist Retention and Delivery Analysis",
    page_icon="🛍️",
    layout="wide"
)


@st.cache_resource
def get_connection():
    """
    Create and reuse the PostgreSQL connection.

    Streamlit reruns the script when users interact with the page.
    Caching avoids creating a new database connection every time.
    """
    return psycopg2.connect(
        host=os.getenv("DB_HOST", "127.0.0.1"),
        port=os.getenv("DB_PORT", "5432"),
        dbname=os.getenv("DB_NAME", "olist"),
        user=os.getenv("DB_USER", "postgres"),
        password=os.getenv("DB_PASSWORD"),
        connect_timeout=5
    )


@st.cache_data(ttl=3600)
def run_query(query):
    """
    Run a SQL query and return its results as a pandas DataFrame.

    Results are cached for one hour so the dashboard stays responsive.
    """
    return pd.read_sql_query(query, get_connection())


# This query calculates the three headline metrics at the top of the dashboard:
# 1. Share of customers who only made one delivered purchase.
# 2. Share of eligible customers who bought again in the following month.
# 3. Share of delivered orders that arrived late.
metrics_query = """
WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        DATE_TRUNC('month', o.order_purchase_timestamp)::date AS order_month
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
),

customer_frequency AS (
    SELECT
        customer_unique_id,
        COUNT(*) AS delivered_order_count
    FROM customer_orders
    GROUP BY customer_unique_id
),

customer_cohorts AS (
    SELECT
        customer_unique_id,
        MIN(order_month) AS cohort_month
    FROM customer_orders
    GROUP BY customer_unique_id
),

dataset_dates AS (
    SELECT MAX(order_month) AS latest_order_month
    FROM customer_orders
),

eligible_customers AS (
    SELECT
        cc.customer_unique_id,
        cc.cohort_month
    FROM customer_cohorts cc
    CROSS JOIN dataset_dates dd
    WHERE cc.cohort_month <= dd.latest_order_month - INTERVAL '1 month'
),

month_one_returning AS (
    SELECT
        COUNT(DISTINCT co.customer_unique_id) AS returning_customers
    FROM customer_orders co
    JOIN eligible_customers ec
        ON co.customer_unique_id = ec.customer_unique_id
    WHERE co.order_month = ec.cohort_month + INTERVAL '1 month'
),

delivery_performance AS (
    SELECT
        COUNT(*) AS delivered_orders,
        COUNT(*) FILTER (
            WHERE order_delivered_customer_date > order_estimated_delivery_date
        ) AS late_orders
    FROM orders
    WHERE order_status = 'delivered'
        AND order_delivered_customer_date IS NOT NULL
        AND order_estimated_delivery_date IS NOT NULL
)

SELECT
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE delivered_order_count = 1
        ) / COUNT(*),
        1
    ) AS one_time_purchase_rate_pct,

    (
        SELECT ROUND(
            100.0
            * (SELECT returning_customers FROM month_one_returning)
            / NULLIF((SELECT COUNT(*) FROM eligible_customers), 0),
            1
        )
    ) AS month_one_retention_pct,

    (
        SELECT ROUND(
            100.0 * late_orders / delivered_orders,
            1
        )
        FROM delivery_performance
    ) AS late_delivery_rate_pct

FROM customer_frequency;
"""


# This is your existing RFM analysis, updated to use clearer names.
rfm_query = """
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
        NTILE(5) OVER (ORDER BY recency DESC) AS r_score,

        CASE
            WHEN frequency = 1 THEN 1
            WHEN frequency = 2 THEN 3
            WHEN frequency >= 3 THEN 5
        END AS f_score,

        NTILE(5) OVER (ORDER BY monetary ASC) AS m_score

    FROM rfm_base
),

rfm_segmented AS (
    SELECT
        *,
        CASE
            WHEN r_score >= 4
                AND f_score >= 4
                AND m_score >= 4
                THEN 'Champions'

            WHEN r_score <= 2
                AND f_score >= 3
                AND m_score >= 3
                THEN 'At Risk'

            WHEN r_score >= 4
                AND f_score = 1
                THEN 'Recent One-Time Purchasers'

            WHEN r_score >= 3
                AND f_score >= 3
                THEN 'Loyal Customers'

            WHEN m_score >= 4
                THEN 'Big Spenders'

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

    ROUND(SUM(monetary), 2) AS total_item_revenue,

    ROUND(
        100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (),
        1
    ) AS pct_of_item_revenue

FROM rfm_segmented
GROUP BY segment
ORDER BY total_item_revenue DESC;
"""


# This query compares customer-review outcomes for late and on-time deliveries.
delivery_query = """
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

    WHERE o.order_status = 'delivered'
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
"""


# This query shows month-one, month-three, and month-six retention
# for customer cohorts with enough data to observe their later purchases.
retention_query = """
WITH dataset_dates AS (
    SELECT
        DATE_TRUNC('month', MAX(order_purchase_timestamp))::date
            AS latest_order_month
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
"""


# Run all queries. If the database is unavailable, show a useful message.
try:
    metrics_df = run_query(metrics_query)
    rfm_df = run_query(rfm_query)
    delivery_df = run_query(delivery_query)
    retention_df = run_query(retention_query)

except Exception:
    st.error(
        "Could not connect to the database. Check that PostgreSQL is running "
        "and that DB_PASSWORD in your .env file is correct."
    )
    st.stop()


# Dashboard title and short introduction.
st.title("Olist E-commerce: Retention and Delivery Analysis")

st.write(
    "Analysis of customer retention, revenue concentration, delivery "
    "performance, and customer satisfaction in the Olist marketplace."
)


# Display the three headline metrics.
metrics = metrics_df.iloc[0]

metric_col_1, metric_col_2, metric_col_3, metric_col_4 = st.columns(4)

metric_col_1.metric(
    "One-Time Purchase Rate",
    f"{metrics['one_time_purchase_rate_pct']}%",
    help="Share of customers with exactly one delivered order."
)

metric_col_2.metric(
    "Month 1 Retention",
    f"{metrics['month_one_retention_pct']}%",
    help="Share of eligible customers who purchased again in the following month."
)

metric_col_3.metric(
    "Repeat Purchase Rate",
    f"{100 - metrics['one_time_purchase_rate_pct']}%",
    help="Share of customers with two or more delivered orders."
)

metric_col_4.metric(
    "Late Delivery Rate",
    f"{metrics['late_delivery_rate_pct']}%",
    help="Share of delivered orders that arrived after the estimated delivery date."
)

# Create a new dashboard section for delivery and satisfaction.
st.divider()
st.header("Delivery Performance and Customer Satisfaction")

# Put delivery categories in a logical order rather than alphabetical order.
delivery_df["delivery_status"] = pd.Categorical(
    delivery_df["delivery_status"],
    categories=["On time or early", "Late"],
    ordered=True
)

delivery_df = delivery_df.sort_values("delivery_status")

delivery_col_1, delivery_col_2 = st.columns(2)

with delivery_col_1:
    # Compare average review scores. The score scale is from 0 to 5.
    review_chart = px.bar(
        delivery_df,
        x="delivery_status",
        y="avg_review_score",
        color="delivery_status",
        text="avg_review_score",
        title="Average Review Score by Delivery Status",
        labels={
            "delivery_status": "Delivery Status",
            "avg_review_score": "Average Review Score"
        },
        range_y=[0, 5]
    )

    review_chart.update_layout(showlegend=False)
    st.plotly_chart(review_chart, use_container_width=True)

with delivery_col_2:
    # Compare the percentage of one- and two-star reviews.
    low_review_chart = px.bar(
        delivery_df,
        x="delivery_status",
        y="low_review_rate_pct",
        color="delivery_status",
        text="low_review_rate_pct",
        title="Low-Review Rate by Delivery Status",
        labels={
            "delivery_status": "Delivery Status",
            "low_review_rate_pct": "Low-Review Rate (%)"
        },
        range_y=[0, 100]
    )

    low_review_chart.update_layout(showlegend=False)
    st.plotly_chart(low_review_chart, use_container_width=True)

# Extract the two delivery rows to produce a plain-English insight.
late_orders = delivery_df[
    delivery_df["delivery_status"] == "Late"
].iloc[0]

on_time_orders = delivery_df[
    delivery_df["delivery_status"] == "On time or early"
].iloc[0]

st.info(
    f"Late orders averaged {late_orders['avg_review_score']} stars, compared "
    f"with {on_time_orders['avg_review_score']} stars for on-time or early "
    f"orders. The low-review rate was {late_orders['low_review_rate_pct']}% "
    f"for late deliveries, versus {on_time_orders['low_review_rate_pct']}% "
    f"for on-time or early deliveries."
)


# Create a retention section.
st.divider()
st.header("Customer Retention by First-Purchase Cohort")

# Turn the wide retention table into a format Plotly can use for one line per period.
retention_chart_df = retention_df.melt(
    id_vars=["cohort_month", "cohort_size"],
    value_vars=[
        "month_1_retention_pct",
        "month_3_retention_pct",
        "month_6_retention_pct"
    ],
    var_name="retention_period",
    value_name="retention_rate_pct"
)

# Replace technical database column names with readable chart labels.
retention_chart_df["retention_period"] = retention_chart_df[
    "retention_period"
].replace(
    {
        "month_1_retention_pct": "Month 1",
        "month_3_retention_pct": "Month 3",
        "month_6_retention_pct": "Month 6"
    }
)

retention_chart = px.line(
    retention_chart_df,
    x="cohort_month",
    y="retention_rate_pct",
    color="retention_period",
    markers=True,
    title="Retention Rate by Customer Cohort",
    labels={
        "cohort_month": "First-Purchase Month",
        "retention_rate_pct": "Retention Rate (%)",
        "retention_period": "Return Period"
    }
)

st.plotly_chart(retention_chart, use_container_width=True)

st.caption(
    "Only cohorts with at least 100 customers and six months of observable "
    "activity are included."
)


# Keep your RFM dashboard section, now with clearer terminology.
st.divider()
st.header("RFM Customer Segmentation")

st.dataframe(rfm_df, use_container_width=True)

rfm_col_1, rfm_col_2 = st.columns(2)

with rfm_col_1:
    revenue_chart = px.bar(
        rfm_df,
        x="segment",
        y="total_item_revenue",
        title="Item Revenue by Customer Segment",
        labels={
            "segment": "Customer Segment",
            "total_item_revenue": "Item Revenue"
        }
    )

    revenue_chart.update_layout(xaxis_tickangle=-30)
    st.plotly_chart(revenue_chart, use_container_width=True)

with rfm_col_2:
    customer_chart = px.pie(
        rfm_df,
        names="segment",
        values="num_customers",
        title="Customer Distribution by Segment"
    )

    st.plotly_chart(customer_chart, use_container_width=True)


# End with the project’s main practical conclusion.
st.divider()
st.subheader("Main Takeaway")

st.write(
    "Repeat purchasing was extremely low across the dataset, while late "
    "delivery was strongly associated with lower review scores and a much "
    "higher rate of low reviews. Improving delivery reliability is therefore "
    "a clear area for further retention and customer-experience investigation."
)