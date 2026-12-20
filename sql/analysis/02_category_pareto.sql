-- Which product categories bring the money? (Pareto / 80-20 analysis)
-- For every category: revenue from the products, share of all revenue, cumulative share
-- (from the biggest category down), number of orders, average price and average review.

WITH category_sales AS (
    SELECT
        i.category,
        SUM(i.price)                AS revenue,
        COUNT(DISTINCT i.order_id)  AS orders,
        AVG(i.price)                AS avg_price
    FROM order_items AS i
    GROUP BY i.category
),

-- the review belongs to the whole order, so each order is counted once per category
category_reviews AS (
    SELECT
        category,
        AVG(review_score) AS avg_review
    FROM (
        SELECT DISTINCT i.category, o.order_id, o.review_score
        FROM order_items AS i
        JOIN orders AS o ON o.order_id = i.order_id
    ) AS order_categories
    GROUP BY category
)

SELECT
    RANK() OVER (ORDER BY s.revenue DESC)                                     AS revenue_rank,
    s.category,
    ROUND(s.revenue, 2)                                                       AS revenue,
    ROUND(s.revenue / SUM(s.revenue) OVER () * 100, 2)                        AS revenue_share_pct,
    ROUND(SUM(s.revenue) OVER (ORDER BY s.revenue DESC) / SUM(s.revenue) OVER () * 100, 2)
                                                                              AS cumulative_share_pct,
    s.orders,
    ROUND(s.avg_price, 2)                                                     AS avg_price,
    ROUND(r.avg_review, 2)                                                    AS avg_review
FROM category_sales AS s
JOIN category_reviews AS r ON r.category = s.category
ORDER BY revenue_rank;
