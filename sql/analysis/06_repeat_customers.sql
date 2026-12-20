-- How many customers order more than once, and how long do they wait before the second order?
-- LEAD() takes the date of the customer's next order.

WITH next_orders AS (
    SELECT
        customer_id,
        customer_order_number,
        purchase_date,
        LEAD(purchase_date) OVER (PARTITION BY customer_id ORDER BY customer_order_number) AS next_purchase_date
    FROM orders
),

second_orders AS (
    SELECT
        customer_id,
        DATE_DIFF('day', purchase_date, next_purchase_date) AS days_to_second_order
    FROM next_orders
    WHERE customer_order_number = 1
      AND next_purchase_date IS NOT NULL
)

SELECT
    (SELECT COUNT(*) FROM customers)                                         AS customers,
    (SELECT COUNT(*) FROM customers WHERE orders_count > 1)                  AS repeat_customers,
    ROUND((SELECT COUNT(*) FROM customers WHERE orders_count > 1)
          / (SELECT COUNT(*) FROM customers) * 100, 2)                       AS repeat_customers_pct,
    ROUND((SELECT SUM(total_spent) FROM customers WHERE orders_count > 1)
          / (SELECT SUM(total_spent) FROM customers) * 100, 2)               AS revenue_from_repeat_pct,
    (SELECT MEDIAN(days_to_second_order) FROM second_orders)                 AS median_days_to_second_order,
    -- many "second orders" are placed on the same day (one basket split into two orders)
    ROUND((SELECT AVG(CASE WHEN days_to_second_order = 0 THEN 1.0 ELSE 0.0 END) FROM second_orders) * 100, 1)
                                                                             AS second_order_same_day_pct;
