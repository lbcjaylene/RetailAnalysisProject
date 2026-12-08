-- cleaning the retail transaction data

SET search_path TO group_schema;

-- count missing customer IDs
SELECT COUNT(*) AS missing_customers
FROM retail_raw
WHERE customer_id IS NULL;

-- count missing product descriptions
SELECT COUNT(*) AS missing_descriptions
FROM retail_raw
WHERE description IS NULL
   OR TRIM(description) = '';

-- count canceled transactions
SELECT COUNT(*) AS canceled_transactions
FROM retail_raw
WHERE invoice ILIKE 'C%';

-- count nonpositive quantities
SELECT COUNT(*) AS invalid_quantities
FROM retail_raw
WHERE quantity <= 0;

-- count nonpositive prices
SELECT COUNT(*) AS invalid_prices
FROM retail_raw
WHERE unit_price <= 0;

-- identify exact duplicate records
SELECT
    COUNT(*) -
    COUNT(DISTINCT (
        invoice,
        stock_code,
        description,
        quantity,
        invoice_date,
        unit_price,
        customer_id,
        country
    )) AS duplicate_records
FROM retail_raw;

-- inspect frequently occurring stock codes
SELECT
    stock_code,
    COUNT(*) AS occurrences
FROM retail_raw
GROUP BY stock_code
ORDER BY occurrences DESC
LIMIT 20;

-- create cleaned purchase dataset
CREATE TABLE retail_clean AS
SELECT
    TRIM(invoice) AS invoice,
    TRIM(stock_code) AS stock_code,
    TRIM(description) AS description,
    quantity,
    invoice_date,
    unit_price,
    customer_id::INTEGER AS customer_id,
    TRIM(country) AS country
FROM retail_raw
WHERE customer_id IS NOT NULL
    AND customer_id = TRUNC(customer_id)
    AND invoice IS NOT NULL
    AND TRIM(invoice) <> ''
    AND invoice NOT ILIKE 'C%'
    AND stock_code IS NOT NULL
    AND TRIM(stock_code) <> ''
    AND description IS NOT NULL
    AND TRIM(description) <> ''
    AND invoice_date IS NOT NULL
    AND quantity > 0
    AND unit_price > 0;

-- compare original and cleaned record counts
SELECT
    (SELECT COUNT(*) FROM retail_raw) AS original_records,
    (SELECT COUNT(*) FROM retail_clean) AS cleaned_records,
    (SELECT COUNT(*) FROM retail_raw) -
    (SELECT COUNT(*) FROM retail_clean) AS removed_records;

-- preview cleaned data
SELECT *
FROM retail_clean
LIMIT 10;
