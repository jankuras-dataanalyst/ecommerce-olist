-- CUSTOMERS: one row per real customer (customer_unique_id).
-- The state is taken from the customer's first order.
-- cohort_month = the month of the first order; it is used for the retention analysis.

CREATE OR REPLACE TABLE customers AS
WITH totals AS (
    SELECT
        customer_id,
        COUNT(*)            AS orders_count,
        SUM(order_value)    AS total_spent,
        MIN(purchase_date)  AS first_order_date,
        MAX(purchase_date)  AS last_order_date
    FROM orders
    GROUP BY customer_id
)

SELECT
    t.customer_id,
    o.customer_state,
    t.first_order_date,
    t.last_order_date,
    DATE_TRUNC('month', t.first_order_date) AS cohort_month,
    t.orders_count,
    ROUND(t.total_spent, 2) AS total_spent,
    CASE WHEN t.orders_count > 1 THEN 'Repeat customer' ELSE 'One-time customer' END AS customer_type
FROM totals AS t
JOIN orders AS o
    ON o.customer_id = t.customer_id
   AND o.customer_order_number = 1
ORDER BY t.first_order_date, t.customer_id;
