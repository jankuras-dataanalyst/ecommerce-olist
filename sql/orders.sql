-- ORDERS: one row per order.
-- Who bought and when, for how much, how fast it arrived and what review it got.

-- An order can have many products: add them up, so that there is one row per order
WITH items AS (
    SELECT
        order_id,
        SUM(price)         AS items_value,
        SUM(freight_value) AS freight_value
    FROM 'data/raw/olist_order_items_dataset.csv'
    GROUP BY order_id
),

-- An order can be paid in parts: the biggest part gets number 1
payments AS (
    SELECT
        order_id,
        payment_type,
        ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY payment_value DESC, payment_sequential) AS payment_number
    FROM 'data/raw/olist_order_payments_dataset.csv'
),

-- Some orders have two reviews: the newest one gets number 1
reviews AS (
    SELECT
        order_id,
        review_score,
        ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY review_answer_timestamp DESC, review_id) AS review_number
    FROM 'data/raw/olist_order_reviews_dataset.csv'
),

joined AS (
    SELECT
        o.order_id,
        c.customer_unique_id                      AS customer_id,  -- the raw customer_id is different in every order
        c.customer_state,
        o.order_purchase_timestamp                AS purchase_time,
        CAST(o.order_purchase_timestamp AS DATE)  AS purchase_date,
        ROUND(i.items_value, 2)                   AS items_value,
        ROUND(i.freight_value, 2)                 AS freight_value,
        ROUND(i.items_value + i.freight_value, 2) AS order_value,
        REPLACE(p.payment_type, '_', ' ')         AS payment_type,
        DATE_DIFF('day', o.order_purchase_timestamp, o.order_delivered_customer_date)      AS delivery_days,
        DATE_DIFF('day', o.order_estimated_delivery_date, o.order_delivered_customer_date) AS days_late,
        r.review_score
    FROM 'data/raw/olist_orders_dataset.csv' AS o
    JOIN 'data/raw/olist_customers_dataset.csv' AS c ON c.customer_id = o.customer_id
    JOIN items AS i         ON i.order_id = o.order_id
    LEFT JOIN payments AS p ON p.order_id = o.order_id AND p.payment_number = 1
    LEFT JOIN reviews AS r  ON r.order_id = o.order_id AND r.review_number = 1
    WHERE o.order_status NOT IN ('canceled', 'unavailable')  -- these are not sales
      AND o.order_purchase_timestamp >= '2017-01-01'         -- the months before and after
      AND o.order_purchase_timestamp <  '2018-09-01'         -- have almost no orders
)

SELECT
    *,
    CASE
        WHEN days_late IS NULL THEN 'Not delivered'
        WHEN days_late <= 0    THEN 'On time'
        WHEN days_late <= 3    THEN '1-3 days late'
        WHEN days_late <= 7    THEN '4-7 days late'
        ELSE '8+ days late'
    END AS delivery_status,
    -- Power BI sorts text by the alphabet, so this number gives the right order
    CASE
        WHEN days_late IS NULL THEN 5
        WHEN days_late <= 0    THEN 1
        WHEN days_late <= 3    THEN 2
        WHEN days_late <= 7    THEN 3
        ELSE 4
    END AS delivery_status_order
FROM joined
ORDER BY purchase_date, order_id;
