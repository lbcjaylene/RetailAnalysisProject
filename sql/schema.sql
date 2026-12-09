-- create normalized relational databse

SET search_path TO group14;

-- transaction to check for inconsistent invoice information

BEGIN;
DO $$
BEGIN   
    IF EXISTS (
      SELECT invoice
        FROM retail_clean
        GROUP BY invoice
        HAVING COUNT(DISTINCT (
            customer_id, country
        )) > 1
        OR MAX(invoice_date) - MIN(invoice_date)
            > INTERVAL '2 minutes' 
    ) THEN
        RAISE EXCEPTION
            'Conflicting invoice information found';
    END IF;
END $$;

-- customers table
CREATE TABLE customers (
    customer_id INTEGER PRIMARY KEY
);

-- products table
CREATE TABLE products (
    stock_code VARCHAR(20) PRIMARY KEY,
    description TEXT NOT NULL
);

-- invoices table
CREATE TABLE invoices (
    invoice_id VARCHAR(20) PRIMARY KEY,
    customer_id INTEGER NOT NULL
        REFERENCES customers(customer_id),
    invoice_date TIMESTAMP NOT NULL,
    country VARCHAR(100)
);

-- invoice items table
CREATE TABLE invoice_items (
    item_id BIGSERIAL PRIMARY KEY,
    invoice_id VARCHAR(20) NOT NULL
        REFERENCES invoices(invoice_id),
    stock_code VARCHAR(20) NOT NULL
        REFERENCES products(stock_code),
    quantity INTEGER NOT NULL
        CHECK (quantity > 0),
    unit_price NUMERIC NOT NULL
        CHECK (unit_price > 0)
);

-- populate customers
INSERT INTO customers (customer_id)
SELECT DISTINCT customer_id
FROM retail_clean;

-- populate products using the most frequent description
INSERT INTO products (stock_code, description)
SELECT DISTINCT ON (stock_code)
    stock_code,
    description
FROM (
    SELECT
        stock_code,
        description,
        COUNT(*) AS frequency
    FROM retail_clean
    GROUP BY stock_code, description
) AS product_descriptions
ORDER BY stock_code, frequency DESC, description;

-- populate invoices using the earliest timestamp
INSERT INTO invoices (
    invoice_id,
    customer_id,
    invoice_date,
    country
)
SELECT
    invoice,
    customer_id,
    MIN(invoice_date),
    country
FROM retail_clean
GROUP BY
    invoice,
    customer_id,
    country;

-- populate invoice items
INSERT INTO invoice_items (
    invoice_id,
    stock_code,
    quantity,
    unit_price
)
SELECT
    invoice,
    stock_code,
    quantity,
    unit_price
FROM retail_clean;

-- create indexes on commonly queried columns
CREATE INDEX idx_invoices_customer
ON invoices(customer_id);

CREATE INDEX idx_invoices_date
ON invoices(invoice_date);

CREATE INDEX idx_items_invoice
ON invoice_items(invoice_id);

CREATE INDEX idx_items_product
ON invoice_items(stock_code);

COMMIT;

-- verify table counts
SELECT 'customers' AS table_name, COUNT(*) AS records
FROM customers

UNION ALL

SELECT 'products', COUNT(*)
FROM products

UNION ALL

SELECT 'invoices', COUNT(*)
FROM invoices

UNION ALL

SELECT 'invoice_items', COUNT(*)
FROM invoice_items;

-- verify joined record count
SELECT COUNT(*) AS joined_records
FROM customers c
JOIN invoices i
    ON c.customer_id = i.customer_id
JOIN invoice_items ii
    ON i.invoice_id = ii.invoice_id
JOIN products p
    ON ii.stock_code = p.stock_code;

