-- Load CSVs into the schema. Run this from the directory containing the csv_files/ folder,
-- or edit the paths below to point to wherever you saved the CSVs.
-- Order matters: parent tables (referenced by FKs) must load before child tables.

\copy product_category_name_translation FROM 'csv_files/csv/product_category_name_translation.csv' WITH (FORMAT csv, HEADER true)
\copy customers FROM 'csv_files/csv/customers.csv' WITH (FORMAT csv, HEADER true)
\copy sellers FROM 'csv_files/csv/sellers.csv' WITH (FORMAT csv, HEADER true)
\copy geolocation FROM 'csv_files/csv/geolocation.csv' WITH (FORMAT csv, HEADER true)
\copy products FROM 'csv_files/csv/products.csv' WITH (FORMAT csv, HEADER true)
\copy orders FROM 'csv_files/csv/orders.csv' WITH (FORMAT csv, HEADER true)
\copy order_items FROM 'csv_files/csv/order_items.csv' WITH (FORMAT csv, HEADER true)
\copy order_payments FROM 'csv_files/csv/order_payments.csv' WITH (FORMAT csv, HEADER true)
\copy order_reviews(review_id, order_id, review_score, review_comment_title, review_comment_message, review_creation_date, review_answer_timestamp) FROM 'csv_files/csv/order_reviews.csv' WITH (FORMAT csv, HEADER true)
\copy leads_qualified FROM 'csv_files/csv/leads_qualified.csv' WITH (FORMAT csv, HEADER true)
\copy leads_closed FROM 'csv_files/csv/leads_closed.csv' WITH (FORMAT csv, HEADER true)
