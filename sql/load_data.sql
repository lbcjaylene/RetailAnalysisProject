-- load original dataset into staging table

SET search_path TO group14;
\copy retail_raw FROM 'data/online_retail_II.csv' WITH (FORMAT CSV, HEADER TRUE)

-- verifies the total records
SELECT COUNT(*) AS total_records
FROM retail_raw;

-- preview the imported data
SELECT * 
FROM retail_raw
LIMIT 10;

-- verify the data range
SELECT
    MIN(invoice_date) AS earliest_date,
    MAX(invoice_date) AS latest_date
FROM retail_raw;
