-- SELLER GROUPS: do a few sellers make most of the sales?
-- Sellers are put in order from the biggest one and divided into 10 equal groups.

WITH sellers AS (
    SELECT
        seller_id,
        SUM(price) AS revenue
    FROM 'data/clean/order_items.csv'
    GROUP BY seller_id
),

numbered AS (
    SELECT
        seller_id,
        revenue,
        NTILE(10) OVER (ORDER BY revenue DESC, seller_id) AS seller_group
    FROM sellers
),

ten_groups AS (
    SELECT
        seller_group,
        COUNT(*)     AS sellers,
        SUM(revenue) AS revenue
    FROM numbered
    GROUP BY seller_group
)

SELECT
    seller_group,
    CASE
        WHEN seller_group = 1 THEN 'Top 10%'
        ELSE CONCAT(seller_group * 10 - 9, '-', seller_group * 10, '%')  -- group 2 is '11-20%'
    END                                             AS seller_group_name,
    sellers,
    ROUND(revenue, 2)                               AS revenue,
    ROUND(revenue / SUM(revenue) OVER () * 100, 1)  AS revenue_share_pct
FROM ten_groups
ORDER BY seller_group;
