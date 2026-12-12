# Olist E-commerce: Customer Retention and Revenue Analysis
An SQL and Python project that analyses approximately 95,000 customers from a Brazilian e-commerce marketplace to identify customer retention patterns, higher-value customer segments, and the relationship between delivery performance and customer satisfaction.

## Business Question
What does customer retention and value look like in the Olist marketplace, and how is delivery performance associated with customer satisfaction?

## Key Results
- 97.0% of customers made only one delivered purchase, while 3.0% made two or more delivered purchases.

- Month 1 retention was 0.5%, with cohort retention remaining below 1% across the observed periods.

- 8.1% of delivered orders with recorded delivery dates arrived late.

- Late deliveries had an average review score of 2.57, compared with 4.29 for on-time or early deliveries.

- Big Spenders represented 22.2% of customers but generated 41.9% of item revenue.

## Project Overview
This project analyses the Olist Brazilian E-commerce dataset (2016-2018) which is a real and multi-table relational dataset, which covers approximately 99,000 orders across customers, products, sellers, payments, and reviews.

**Data source:**[Brazilian E-Commerce Public Dataset by Olist on Kaggle] (https://www.kaggle.com/olistbr/brazilian-ecommerce)

A PostgreSQL database was built from the source tables, as was an analytical data model with primary and foreign keys. SQL and Python were used to investigate customer retention, revenue, delivery performance, and customer satisfaction.

This project includes:
- Customer cohort-retention analysis
- RFM-based customer segmentation
- Delivery-delay and review-score analysis
- A Streamlit dashboard connected directly to PostgreSQL.

## Key Definitions
- **Analysis period:** 2016–2018
- **Customer:** `customer_unique_id`, which identifies a person across orders
- **Completed purchase:** an order with `order_status = 'delivered'`
- **Item revenue:** `SUM(order_items.price)`; freight is excluded
- **Recency:** days from a customer’s latest delivered purchase to the latest delivered purchase in the dataset

## Methodology

### 1. Database design and data preparation
The source SQLite file was converted into PostgreSQL, then a schema was designed with appropriate primary and foreign keys using the correct data types.

### 2. Exploratory analysis 
SQL aggregations were used to understand order volume, customer count, item revenue, average order value, and geographic distribution.

### 3. Customer segmentation

RFM segmentation was performed using delivered orders only.

- **Recency**: days between a customer's most recent delivered purchase and the final delivered purchase in the dataset
- **Frequency**: number of delivered orders per customer
- **Monetary**: item revenue from delivered orders, excluding freight

Customers were identified using 'customer_unique_id' rather than 'customer_id' because a single person may have multiple customer records in the data source.

### 4. Cohort-retention analysis

Customers were grouped by the month of their first delivered purchase. Their activity was then measured one, three, and six months later to calculate repeat-purchase retention rates. Cohorts without sufficient time remaining in the dataset were excluded from the six-month comparison.

### 5. Delivery and review analysis

Delivered orders were classified as **On time or early** or **Late** by comparing the actual delivery date with the estimated delivery date. Average delivery time, average review score, and the share of low reviews (one or two stars) were compared between the two groups.

### 6. Dashboard

A Streamlit dashboard queries PostgreSQL directly and presents headline retention and delivery metrics, cohort-retention trends, delivery-review comparisons, and RFM segmentation.

## Key Findings

### 1. Repeat purchasing was extremely low
- 97% of customers made only one delivered purchase.
- Only 3% of customers made two or more delivered purchases.
- Across all customer cohorts with sufficient observation time, Month 1 was 0.5%.
- Six-month retention remained below 0.5% for every cohort.

This indicates that improving customer retention is likely a significant commercial opportunity for Olist.

### 2. Late delivery was strongly associated with poor customer satisfaction
An on time or early delivery status scored an average review score of 4.29 and a low-review rate (1-2 stars) of 9.2%. 
In contrast, a late delivery status had an average review score of 2.57 and a low-review rate of 54.0%. 

Late deliveries were associated with substantially lower review scores and a far higher rate of low reviews. This does not prove that lateness was the main factor in a negative review, however, it identifies delivery reliability as a high-priority area for further investigation.


### 3. Revenue was concentrated among higher-spending customers
- Big Spenders represented 22.2% of customers and 41.9% of item revenue.
- Recent one-time purchasers represented 38.7% of customers and 38.4% of item revenue.
- Champions were a very small group, consistent with the dataset's 3% repeat-purchase rate, reflecting the dataset's low repeat-purchase rate.


## Dashboard
![Dashboard headline metrics](screenshots/dashboard_headline_metrics.png)
*Key metrics show that 97.0% of customers made only one delivered purchase, and 3.0% made two or more delivered purchases. Month 1 retention was 0.5% and 8.1% of delivered orders with recorded delivery dates arrived late.*

![Delivery performance and customer satisfaction](screenshots/delivery_performance_reviews.png)
*Late deliveries were linked with significantly poorer customer satisfaction; average review scores fell from 4.29 for on-time or early orders to 2.57 for late orders, while the low-review rate rose from 9.2% to 54.0%*

![Customer retention by first-purchase cohort](screenshots/cohort_retention.png)
*Retention remained below 1% across all cohorts at Month 1, Month 3, and Month 6, confirming that repeat purchasing was limited in the dataset.*


![RFM segment summary table](screenshots/rfm_segment_summary.png)
*The RFM summary shows that Big Spenders represented 22.2% of customers but generated 41.9% of item revenue, while Recent One-Time Purchasers represented the largest customer segment at 38.7%.*

![Revenue and customer distribution by RFM segment](screenshots/rfm_charts_takeaway.png)
*Revenue was concentrated among Big Spenders and Recent One-Time Purchasers. Combined with the low cohort-retention rates, this indicates a strong opportunity to improve customer retention and delivery reliability.*

## How To Run This Project

### Prerequisites
- PostgreSQL
- Python 3.10 or later
- The Olist CSV files saved in the 'csv_files/' folder

### Setup
1. Clone this repository and open the project folder in a terminal.
2. Implement the PostgreSQL database named 'olist'.
3. Run schema.sql to initiate the tables:
psql -U postgres -d olist -f schema.sql
4. Load the CSV data:
psql -U postgres -d olist -f load.sql
5. Open a new .env file in the project and add:
DB_PASSWORD=your_postgres_password
6. Install the Python dependencies.
7. Run the dashboard using the following: 
streamlit run app.py

## Future Improvements
- Analyse which product categories, sellers, and regions have the highest late-delivery rates.
- Test whether late delivery is associated with lower repeat-purchase rates.
- Add automated data-refresh and validation checks for a production-style pipeline.


















