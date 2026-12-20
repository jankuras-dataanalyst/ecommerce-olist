-- Cohort retention: do customers come back?
-- A cohort = all customers whose first order was in the same month.
-- For every cohort and every month after the first order: how many of those customers ordered again,
-- as a number and as % of the cohort.

WITH customer_months AS (
    SELECT DISTINCT
        c.customer_id,
        c.cohort_month,
        DATE_TRUNC('month', o.purchase_date) AS order_month
    FROM orders AS o
    JOIN customers AS c ON c.customer_id = o.customer_id
),

cohort_sizes AS (
    SELECT
        cohort_month,
        COUNT(*) AS cohort_customers
    FROM customers
    GROUP BY cohort_month
),

activity AS (
    SELECT
        cohort_month,
        DATE_DIFF('month', cohort_month, order_month) AS months_after_first_order,
        COUNT(*)                                      AS active_customers
    FROM customer_months
    GROUP BY cohort_month, DATE_DIFF('month', cohort_month, order_month)
)

SELECT
    a.cohort_month,
    s.cohort_customers,
    a.months_after_first_order,
    a.active_customers,
    ROUND(a.active_customers / s.cohort_customers * 100, 2) AS retention_pct
FROM activity AS a
JOIN cohort_sizes AS s ON s.cohort_month = a.cohort_month
ORDER BY a.cohort_month, a.months_after_first_order;
