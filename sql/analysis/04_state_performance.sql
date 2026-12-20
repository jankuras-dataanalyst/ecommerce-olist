-- Sales and delivery by Brazilian state (where the customer lives).
-- Freight share = how much of the order value is the delivery cost.

SELECT
    customer_state                                                    AS state,
    COUNT(*)                                                          AS orders,
    ROUND(SUM(order_value), 2)                                        AS revenue,
    ROUND(SUM(order_value) / SUM(SUM(order_value)) OVER () * 100, 1)  AS revenue_share_pct,
    ROUND(AVG(order_value), 2)                                        AS avg_order_value,
    ROUND(SUM(freight_value) / SUM(order_value) * 100, 1)             AS freight_share_pct,
    ROUND(AVG(delivery_days), 1)                                      AS avg_delivery_days,
    ROUND(AVG(CASE WHEN days_late > 0 THEN 1.0 ELSE 0.0 END) * 100, 1) AS late_orders_pct,
    ROUND(AVG(review_score), 2)                                       AS avg_review
FROM orders
WHERE delivery_status <> 'Not delivered'
GROUP BY customer_state
ORDER BY revenue DESC;
