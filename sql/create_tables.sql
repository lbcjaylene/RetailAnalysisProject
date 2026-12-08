-- Customer Purchasing Behavior Analysis

SET search_path TO group14;
CREATE TABLE retail_raw (
    invoice VARCHAR(20),
    stock_code VARCHAR(20),
    description TEXT,
    quantity INTEGER,
    invoice_date TIMESTAMP,
    unit_price NUMERIC,
    customer_id NUMERIC,
    country VARCHAR(100)
)
