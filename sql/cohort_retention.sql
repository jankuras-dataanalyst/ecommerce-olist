-- COHORT RETENTION: do customers come back?
-- A cohort is all customers whose first order was in the same month.
-- For every cohort: how many of them ordered again 1, 2, 3 ... 12 months later.

-- Every month in which a customer ordered something
WITH active_months AS (
    SELECT DISTINCT
        c.customer_id,
        c.cohort_month,
        DATE_DIFF('month', c.cohort_month, o.purchase_date) AS months_after_first_order
    FROM 'data/clean/orders.csv' AS o
    JOIN 'data/clean/customers.csv' AS c ON c.customer_id = o.customer_id
),

cohorts AS (
    SELECT
        cohort_month,
        COUNT(*) AS cohort_customers
    FROM 'data/clean/customers.csv'
    GROUP BY cohort_month
)

SELECT
    a.cohort_month,
    a.months_after_first_order,
    c.cohort_customers,
    COUNT(*)                                       AS active_customers,
    ROUND(COUNT(*) / c.cohort_customers * 100, 2)  AS retention_pct
FROM active_months AS a
JOIN cohorts AS c ON c.cohort_month = a.cohort_month
WHERE a.months_after_first_order BETWEEN 1 AND 12
GROUP BY a.cohort_month, a.months_after_first_order, c.cohort_customers
ORDER BY a.cohort_month, a.months_after_first_order;
