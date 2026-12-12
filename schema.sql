-- Olist E-commerce Dataset - PostgreSQL Schema
-- Designed from the raw SQLite export, which had NO primary or foreign keys defined.
-- Keys and constraints below were added deliberately based on inspecting the data
-- (uniqueness checks, orphan-record checks) rather than assumed.

DROP TABLE IF EXISTS order_reviews CASCADE;
DROP TABLE IF EXISTS order_payments CASCADE;
DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS product_category_name_translation CASCADE;
DROP TABLE IF EXISTS sellers CASCADE;
DROP TABLE IF EXISTS customers CASCADE;
DROP TABLE IF EXISTS geolocation CASCADE;
DROP TABLE IF EXISTS leads_qualified CASCADE;
DROP TABLE IF EXISTS leads_closed CASCADE;

-- Lookup table: Portuguese -> English category names
CREATE TABLE product_category_name_translation (
    product_category_name          TEXT PRIMARY KEY,
    product_category_name_english  TEXT
);

-- Customers. Note: customer_id is unique per ORDER in this dataset;
-- customer_unique_id identifies the actual person across multiple orders.
CREATE TABLE customers (
    customer_id                TEXT PRIMARY KEY,
    customer_unique_id         TEXT NOT NULL,
    customer_zip_code_prefix   INTEGER,
    customer_city              TEXT,
    customer_state             CHAR(2)
);

CREATE TABLE sellers (
    seller_id               TEXT PRIMARY KEY,
    seller_zip_code_prefix  INTEGER,
    seller_city             TEXT,
    seller_state            CHAR(2)
);

CREATE TABLE products (
    product_id                   TEXT PRIMARY KEY,
    product_category_name        TEXT REFERENCES product_category_name_translation(product_category_name),
    product_name_lenght          NUMERIC,
    product_description_lenght   NUMERIC,
    product_photos_qty           NUMERIC,
    product_weight_g             NUMERIC,
    product_length_cm            NUMERIC,
    product_height_cm            NUMERIC,
    product_width_cm             NUMERIC
);

CREATE TABLE orders (
    order_id                        TEXT PRIMARY KEY,
    customer_id                     TEXT NOT NULL REFERENCES customers(customer_id),
    order_status                    TEXT,
    order_purchase_timestamp        TIMESTAMP,
    order_approved_at               TIMESTAMP,
    order_delivered_carrier_date    TIMESTAMP,
    order_delivered_customer_date   TIMESTAMP,
    order_estimated_delivery_date   TIMESTAMP
);

CREATE TABLE order_items (
    order_id             TEXT NOT NULL REFERENCES orders(order_id),
    order_item_id        INTEGER NOT NULL,
    product_id            TEXT NOT NULL REFERENCES products(product_id),
    seller_id             TEXT NOT NULL REFERENCES sellers(seller_id),
    shipping_limit_date   TIMESTAMP,
    price                 NUMERIC(10,2),
    freight_value         NUMERIC(10,2),
    PRIMARY KEY (order_id, order_item_id)
);

CREATE TABLE order_payments (
    order_id               TEXT NOT NULL REFERENCES orders(order_id),
    payment_sequential     INTEGER NOT NULL,
    payment_type           TEXT,
    payment_installments   INTEGER,
    payment_value          NUMERIC(10,2),
    PRIMARY KEY (order_id, payment_sequential)
);

-- review_id is NOT unique on its own in the source data (duplicates exist),
-- so we use a surrogate key and keep review_id as a plain column.
CREATE TABLE order_reviews (
    review_pk                  SERIAL PRIMARY KEY,
    review_id                  TEXT NOT NULL,
    order_id                   TEXT NOT NULL REFERENCES orders(order_id),
    review_score               INTEGER,
    review_comment_title       TEXT,
    review_comment_message     TEXT,
    review_creation_date       TIMESTAMP,
    review_answer_timestamp    TIMESTAMP
);

-- No natural single key (zip codes repeat many times with slightly different lat/lng)
CREATE TABLE geolocation (
    geolocation_zip_code_prefix   INTEGER,
    geolocation_lat               NUMERIC(10,6),
    geolocation_lng               NUMERIC(10,6),
    geolocation_city              TEXT,
    geolocation_state             CHAR(2)
);

-- Bonus tables (marketing leads) - optional, not needed for the core RFM/cohort project
CREATE TABLE leads_qualified (
    mql_id               TEXT PRIMARY KEY,
    first_contact_date   DATE,
    landing_page_id      TEXT,
    origin                TEXT
);

CREATE TABLE leads_closed (
    mql_id                            TEXT PRIMARY KEY REFERENCES leads_qualified(mql_id),
    seller_id                         TEXT,
    sdr_id                             TEXT,
    sr_id                              TEXT,
    won_date                           TIMESTAMP,
    business_segment                   TEXT,
    lead_type                          TEXT,
    lead_behaviour_profile             TEXT,
    has_company                        BOOLEAN,
    has_gtin                           BOOLEAN,
    average_stock                      TEXT,
    business_type                      TEXT,
    declared_product_catalog_size      NUMERIC,
    declared_monthly_revenue           NUMERIC(12,2)
);

-- Helpful indexes for the analytical queries we'll run later
CREATE INDEX idx_orders_customer_id ON orders(customer_id);
CREATE INDEX idx_orders_purchase_ts ON orders(order_purchase_timestamp);
CREATE INDEX idx_order_items_product_id ON order_items(product_id);
CREATE INDEX idx_order_items_seller_id ON order_items(seller_id);
CREATE INDEX idx_order_payments_order_id ON order_payments(order_id);
CREATE INDEX idx_order_reviews_order_id ON order_reviews(order_id);
CREATE INDEX idx_customers_unique_id ON customers(customer_unique_id);
