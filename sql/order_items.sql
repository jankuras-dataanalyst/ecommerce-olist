-- ORDER ITEMS: one row per product sold, with its category and its seller.

SELECT
    i.order_id,
    -- 610 products have no category, and two categories have no English name in the data
    CASE
        WHEN p.product_category_name IS NULL THEN 'unknown'
        WHEN p.product_category_name = 'pc_gamer' THEN 'pc gamer'
        WHEN p.product_category_name = 'portateis_cozinha_e_preparadores_de_alimentos' THEN 'portable kitchen appliances'
        ELSE REPLACE(t.product_category_name_english, '_', ' ')
    END AS category,
    i.seller_id,
    s.seller_state,
    i.price
FROM 'data/raw/olist_order_items_dataset.csv' AS i
JOIN 'data/clean/orders.csv' AS o ON o.order_id = i.order_id  -- only the orders kept in orders.sql
LEFT JOIN 'data/raw/olist_products_dataset.csv' AS p ON p.product_id = i.product_id
LEFT JOIN 'data/raw/product_category_name_translation.csv' AS t ON t.product_category_name = p.product_category_name
LEFT JOIN 'data/raw/olist_sellers_dataset.csv' AS s ON s.seller_id = i.seller_id
ORDER BY i.order_id, i.order_item_id;
