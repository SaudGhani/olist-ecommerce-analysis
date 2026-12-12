# Olist E-commerce SQL Project — Setup

This project uses the Olist Brazilian E-commerce dataset to analyse customer retention, revenue, and delivery performance.

The original SQLite dataset was converted into a relational PostgreSQL database with primary keys, foreign keys, and indexes. SQL and Python are used to analyse the data, with a Streamlit dashboard providing interactive visualisations.

The project was built and tested using PostgreSQL 16.

## Project Files

- `schema.sql` — creates all 11 tables, with primary keys, foreign keys, and indexes.
- `load.sql` — loads the CSV data into PostgreSQL in the correct order.
- `app.py` - Streamlit dashboard connected to PostgreSQL.
- `Report.md`- Detailed project methodology, analysis, results, and findings.
- `analysis/` - Four SQL analysis scripts covering RFM segmentation, cohort retention, retention summaries, and delivery performance.
- `screenshots/` - Dashboard and visualisation screenshots.
- `csv_files/csv/` — the Olist dataset CSV files.

## Prerequisites

Before starting, the following are needed:
- PostgreSQL 16 or later
- pgAdmin 4
- Python 3.10 or later
- The Olist dataset CSV files from Kaggle

Dataset source: Brazilian E-Commerce Public Dataset by Olist — Kaggle

## Step 1: Download the dataset

Download the Olist dataset from Kaggle and extract the CSV files into the csv_files/csv/ folder.

The folder should contain the CSV files directly, for example:

ecommerce_project/
    schema.sql
    load.sql
    app.py
    csv_files/
      csv/
        customers.csv
        orders.csv
        order_items.csv
        sellers.csv
        ...

The CSV filenames and folder location must match the paths specified in load.sql.

## Step 2: Create the PostgreSQL Database

1. Open pgAdmin.
2. Right-click **Databases** and select **Create → Database**.
3. Name the database olist.
4. Save.


## Step 3: Create the Database Tables

**Warning**: Running schema.sql drops and recreates existing project tables. Do not run it against a database containing data you want to preserve.

1. In pgAdmin, select the olist database.
2. Open the Query Tool.
3. Open schema.sql using File → Open.
4. Execute the script using F5.

This creates the database tables, primary keys, foreign keys, and indexes.

## Step 4: Load the CSV Data

The load.sql script uses \copy, which is a PostgreSQL psql command. It cannot be executed directly through the standard pgAdmin Query Tool.

**Option A: Using the psql Tool (Recommended)**

1. In pgAdmin, right-click the olist database.
2. Select PSQL Tool.
3. Execute the loading script using:

`\i 'C:/path/to/ecommerce_project/load.sql'`

Make sure the CSV paths inside load.sql correctly point to your extracted csv_files/csv/
 folder. If necessary, update the paths to match your local project location.

**Option B: Using pgAdmin Import/Export**

Alternatively, each CSV can be imported individually:

1. Right-click the corresponding database table.
2. Select **Import/Export Data**.
3. Select the matching CSV file.
4. Set the format to CSV and enable the Header option.
5. Import the data.

Repeat for all 11 tables.

## Step 5: Verify it worked

After loading the data, run the following query in pgAdmin's Query Tool to check the row counts:

```sql
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL
SELECT 'geolocation', COUNT(*) FROM geolocation
UNION ALL
SELECT 'leads_closed', COUNT(*) FROM leads_closed
UNION ALL
SELECT 'leads_qualified', COUNT(*) FROM leads_qualified
UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL
SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL
SELECT 'order_reviews', COUNT(*) FROM order_reviews
UNION ALL
SELECT 'orders', COUNT(*) FROM orders
UNION ALL
SELECT 'product_category_name_translation', COUNT(*) FROM product_category_name_translation
UNION ALL
SELECT 'products', COUNT(*) FROM products
UNION ALL
SELECT 'sellers', COUNT(*) FROM sellers
ORDER BY table_name;
```

## Step 6: Set Up the Python Environment

Open a terminal in the main project folder.

Create a virtual environment:

`python -m venv .venv`

Activate it on Windows:

`.venv\Scripts\activate`

Install the required Python packages:

`pip install -r requirements.txt`

## Step 7: Configure the Database Connection

The dashboard uses environment variables to connect to PostgreSQL.

1. Create a copy of .env.example in the project root.
2. Rename the copy to .env.
3. Enter your local PostgreSQL connection details.

Example:
```
DB_HOST=127.0.0.1
DB_PORT=5432
DB_NAME=olist
DB_USER=postgres
DB_PASSWORD=your_postgres_password
```
**Important**: The .env file contains local database credentials and should never be uploaded to GitHub.

## Step 8: Launch the Dashboard

Once the database is populated and the Python environment is configured, run:

`streamlit run app.py`

Streamlit will launch the dashboard in your web browser.

## Database Design and Data-Cleaning Decisions

Several decisions were made when converting the original SQLite dataset into a relational PostgreSQL database:

- The original SQLite database contained no primary or foreign key constraints. These were identified and added based on examining the uniqueness and relationships of the source columns.

- review_id in order_reviews contains duplicate values, so it could not be used as a primary key. A surrogate review_pk SERIAL primary key was introduced instead.

- Two product categories (pc_gamer and a Portuguese kitchen-appliance category) existed in the products table but were missing from the category translation lookup. These were added to maintain referential integrity.

- Some columns that appeared to contain integers, such as product_weight_g and declared_product_catalog_size, contained decimal values. These were therefore defined using NUMERIC rather than INTEGER.

For the full analytical methodology, results, and business findings, see Report.md.