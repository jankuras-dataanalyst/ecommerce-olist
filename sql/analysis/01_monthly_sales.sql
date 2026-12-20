-- Monthly sales: orders, customers, revenue, average order value,
-- change vs the previous month (LAG) and revenue since the start (running total).
-- Revenue = value of the items + freight paid by the customer.

WITH monthly AS (
    SELECT
        DATE_TRUNC('month', purchase_date) AS month,
        COUNT(*)                           AS orders,
        COUNT(DISTINCT customer_id)        AS customers,
        SUM(order_value)                   AS revenue
    FROM orders
    GROUP BY DATE_TRUNC('month', purchase_date)
)

SELECT
    month,
    orders,
    customers,
    ROUND(revenue, 2)                                                   AS revenue,
    ROUND(revenue / orders, 2)                                          AS avg_order_value,
    ROUND((revenue / LAG(revenue) OVER (ORDER BY month) - 1) * 100, 1)  AS revenue_change_pct,
    ROUND(SUM(revenue) OVER (ORDER BY month), 2)                        AS revenue_running_total
FROM monthly
ORDER BY month;
