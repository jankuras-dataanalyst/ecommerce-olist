-- Does late delivery hurt the review score?
-- For every delivery status: number of orders, share of orders, average review
-- and the share of bad reviews (1 or 2 stars out of 5).

SELECT
    delivery_status,
    COUNT(*)                                                       AS orders,
    ROUND(COUNT(*) / SUM(COUNT(*)) OVER () * 100, 1)               AS share_of_orders_pct,
    ROUND(AVG(delivery_days), 1)                                   AS avg_delivery_days,
    ROUND(AVG(review_score), 2)                                    AS avg_review,
    ROUND(AVG(CASE WHEN review_score <= 2 THEN 1.0 ELSE 0.0 END) * 100, 1) AS bad_reviews_pct
FROM orders
WHERE review_score IS NOT NULL
GROUP BY delivery_status, delivery_status_order
ORDER BY delivery_status_order;
