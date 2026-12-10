SET search_path TO group14;

\pset format csv
\pset footer off
\o analysis/results/order_values.csv

WITH order_totals AS (
    SELECT
        i.invoice_id,
        i.customer_id,
        i.invoice_date,
        SUM(ii.quantity * ii.unit_price) AS order_value
    FROM invoices i
    JOIN invoice_items ii
        ON i.invoice_id = ii.invoice_id
    GROUP BY
        i.invoice_id,
        i.customer_id,
        i.invoice_date
),
ranked_orders AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY invoice_date, invoice_id
        ) AS purchase_number
    FROM order_totals
)
SELECT
    invoice_id,
    customer_id,
    invoice_date,
    order_value,
    CASE
        WHEN purchase_number = 1 THEN 'First Purchase'
        ELSE 'Repeat Purchase'
    END AS purchase_type
FROM ranked_orders
ORDER BY customer_id, purchase_number;

\o
\pset format aligned
\pset footer on
