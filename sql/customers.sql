-- CUSTOMERS: one row per customer.
-- cohort_month is the month of the first order.

SELECT
    customer_id,
    FIRST(customer_state ORDER BY purchase_time)  AS customer_state,  -- the state in the first order
    DATE_TRUNC('month', MIN(purchase_date))       AS cohort_month,
    COUNT(*)                                      AS orders_count,
    ROUND(SUM(order_value), 2)                    AS total_spent
FROM 'data/clean/orders.csv'
GROUP BY customer_id
ORDER BY customer_id;
