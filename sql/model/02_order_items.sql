-- ORDER ITEMS: one row per product in an order, with its category and its seller.
--
-- Cleaning rules:
--   * only items of the orders kept in 01_orders.sql;
--   * category names are translated to English with the translation file from the dataset;
--     two categories are missing from that file, so they are translated here by hand;
--   * 610 products have no category at all - they are shown as 'unknown';
--   * underscores in names are replaced with spaces ('health_beauty' -> 'health beauty').

CREATE OR REPLACE TABLE order_items AS
SELECT
    i.order_id,
    i.order_item_id AS item_number,
    i.product_id,
    CASE
        WHEN p.product_category_name IS NULL THEN 'unknown'
        WHEN p.product_category_name = 'pc_gamer' THEN 'pc gamer'
        WHEN p.product_category_name = 'portateis_cozinha_e_preparadores_de_alimentos' THEN 'portable kitchen appliances'
        ELSE REPLACE(t.product_category_name_english, '_', ' ')
    END AS category,
    i.seller_id,
    s.seller_state,
    i.price,
    i.freight_value
FROM raw_order_items AS i
JOIN orders AS o                           ON o.order_id = i.order_id
LEFT JOIN raw_products AS p                ON p.product_id = i.product_id
LEFT JOIN raw_category_translation AS t    ON t.product_category_name = p.product_category_name
LEFT JOIN raw_sellers AS s                 ON s.seller_id = i.seller_id
ORDER BY i.order_id, i.order_item_id;
