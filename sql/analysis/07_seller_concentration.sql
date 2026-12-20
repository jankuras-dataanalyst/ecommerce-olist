-- Do a few sellers make most of the sales?
-- Sellers are ranked by revenue and split into 10 equal groups (NTILE):
-- group 1 = the top 10% of sellers, group 10 = the smallest 10%.

WITH seller_sales AS (
    SELECT
        seller_id,
        SUM(price)                 AS revenue,
        COUNT(DISTINCT order_id)   AS orders
    FROM order_items
    GROUP BY seller_id
),

ranked AS (
    SELECT
        seller_id,
        revenue,
        orders,
        NTILE(10) OVER (ORDER BY revenue DESC, seller_id) AS seller_group
    FROM seller_sales
)

SELECT
    seller_group,
    CASE
        WHEN seller_group = 1 THEN 'Top 10%'
        ELSE (seller_group * 10 - 9) || '-' || (seller_group * 10) || '%'
    END                                                       AS seller_group_name,
    COUNT(*)                                                  AS sellers,
    ROUND(SUM(revenue), 2)                                    AS revenue,
    ROUND(SUM(revenue) / SUM(SUM(revenue)) OVER () * 100, 1)  AS revenue_share_pct,
    ROUND(SUM(SUM(revenue)) OVER (ORDER BY seller_group) / SUM(SUM(revenue)) OVER () * 100, 1)
                                                              AS cumulative_share_pct,
    ROUND(MEDIAN(orders), 0)                                  AS median_orders_per_seller
FROM ranked
GROUP BY seller_group
ORDER BY seller_group;
