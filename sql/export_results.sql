-- customer purchasing behavior analysis

SET search_path TO group14;
\pset format csv
\pset footer off

-- compare first orders with subsequent orders

\o analysis/results/purchase_comparison.csv
WITH order_totals AS (
    SELECT
        i.invoice_id,
        i.customer_id,
        i.invoice_date,
        SUM(ii.quantity * ii.unit_price) AS order_total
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
        ) AS order_number
    FROM order_totals
),

customer_groups AS (
    SELECT *,
        CASE
            WHEN order_number = 1
                THEN 'First Purchase'
            ELSE 'Repeat Purchase'
        END AS purchase_type
    FROM ranked_orders
)

SELECT
    purchase_type,
    COUNT(*) AS total_orders,
    ROUND(AVG(order_total), 2) AS average_order_value,
    ROUND(
        PERCENTILE_CONT(0.5) WITHIN GROUP (
            ORDER BY order_total
        )::NUMERIC, 2
    ) AS median_order_value,
    ROUND(SUM(order_total), 2) AS total_revenue
FROM customer_groups
GROUP BY purchase_type;

-- calculate customer retention rates

\o analysis/results/customer_retention.csv
WITH ranked_purchases AS (
    SELECT
        customer_id,
        invoice_date,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY invoice_date, invoice_id
        ) AS purchase_number
    FROM invoices
),

customer_dates AS (
    SELECT
        customer_id,
        MIN(invoice_date) FILTER (
            WHERE purchase_number = 1
        ) AS first_purchase,
        MIN(invoice_date) FILTER (
            WHERE purchase_number = 2
        ) AS second_purchase
    FROM ranked_purchases
    GROUP BY customer_id
),

observation_end AS (
    SELECT MAX(invoice_date) AS end_date
    FROM invoices
),

retention_windows AS (
    SELECT *
    FROM (VALUES (30), (60), (90)) AS w(days)
)

SELECT
    w.days AS retention_days,

    COUNT(*) FILTER (
        WHERE c.first_purchase <=
            e.end_date - w.days * INTERVAL '1 day'
    ) AS eligible_customers,

    COUNT(*) FILTER (
        WHERE c.first_purchase <=
            e.end_date - w.days * INTERVAL '1 day'
        AND c.second_purchase <=
            c.first_purchase + w.days * INTERVAL '1 day'
    ) AS returning_customers,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE c.first_purchase <=
                e.end_date - w.days * INTERVAL '1 day'
            AND c.second_purchase <=
                c.first_purchase + w.days * INTERVAL '1 day'
        )
        / NULLIF(COUNT(*) FILTER (
            WHERE c.first_purchase <=
                e.end_date - w.days * INTERVAL '1 day'
        ), 0),
        2
    ) AS retention_percentage

FROM customer_dates c
CROSS JOIN observation_end e
CROSS JOIN retention_windows w
GROUP BY w.days
ORDER BY w.days;

-- identify frequently co-purchased products

\o analysis/results/product_associations.csv
WITH basket_products AS (
    SELECT DISTINCT
        invoice_id,
        stock_code
    FROM invoice_items
    WHERE stock_code ~ '^[0-9]{5}[A-Za-z]*$'
),

product_frequency AS (
    SELECT
        stock_code,
        COUNT(*) AS purchase_count
    FROM basket_products
    GROUP BY stock_code
),

-- limit analysis to 100 frequently purchased products
top_products AS (
    SELECT *
    FROM product_frequency
    ORDER BY purchase_count DESC, stock_code
    LIMIT 100
),

selected_baskets AS (
    SELECT b.*
    FROM basket_products b
    JOIN top_products t
        ON b.stock_code = t.stock_code
),

product_pairs AS (
    SELECT
        a.stock_code AS product_a,
        b.stock_code AS product_b,
        COUNT(*) AS times_purchased_together
    FROM selected_baskets a
    JOIN selected_baskets b
        ON a.invoice_id = b.invoice_id
        AND a.stock_code < b.stock_code
    GROUP BY a.stock_code, b.stock_code
),

basket_count AS (
    SELECT COUNT(*) AS total_baskets
    FROM invoices
)

SELECT
    p1.description AS product_a,
    p2.description AS product_b,
    pp.times_purchased_together,

    ROUND(
        100.0 * pp.times_purchased_together
        / bc.total_baskets, 2
    ) AS support_percentage,

    ROUND(
        100.0 * pp.times_purchased_together
        / f1.purchase_count, 2
    ) AS confidence_a_to_b,

    ROUND(
        pp.times_purchased_together::NUMERIC
        * bc.total_baskets
        / (f1.purchase_count::NUMERIC
           * f2.purchase_count), 2
    ) AS lift

FROM product_pairs pp
JOIN products p1
    ON pp.product_a = p1.stock_code
JOIN products p2
    ON pp.product_b = p2.stock_code
JOIN product_frequency f1
    ON pp.product_a = f1.stock_code
JOIN product_frequency f2
    ON pp.product_b = f2.stock_code
CROSS JOIN basket_count bc

WHERE pp.times_purchased_together >= 20
ORDER BY lift DESC
LIMIT 20;

-- monthly revenue and month-over-month growth

\o analysis/results/monthly_revenue.csv
WITH monthly_sales AS (
    SELECT
        DATE_TRUNC('month', i.invoice_date) AS month,
        COUNT(DISTINCT i.invoice_id) AS total_orders,
        COUNT(DISTINCT i.customer_id) AS total_customers,
        SUM(ii.quantity * ii.unit_price) AS revenue
    FROM invoices i
    JOIN invoice_items ii
        ON i.invoice_id = ii.invoice_id
    GROUP BY DATE_TRUNC('month', i.invoice_date)
),

monthly_comparison AS (
    SELECT *,
        LAG(revenue) OVER (
            ORDER BY month
        ) AS previous_revenue
    FROM monthly_sales
)

SELECT
    month,
    total_orders,
    total_customers,
    ROUND(revenue, 2) AS monthly_revenue,
    ROUND(
        100.0 * (revenue - previous_revenue)
        / NULLIF(previous_revenue, 0),
        2
    ) AS growth_percentage
FROM monthly_comparison
ORDER BY month;

\o
\pset format aligned
\pset footer on