-- ORDERS: one row per order.
-- Who bought, when, for how much, how it was paid, how fast it arrived and how the customer rated it.
--
-- Cleaning rules:
--   * only orders placed between January 2017 and August 2018 - the months before and after
--     have almost no orders (16 in September 2018, 15 of them canceled), so they would distort monthly trends;
--   * canceled and unavailable orders are not sales, so they are left out;
--   * orders without any item are left out (there is nothing to analyse in them);
--   * a few orders were reviewed twice - only the newest review is kept;
--   * customer_id in the raw data is a new number for every order. The real person is customer_unique_id,
--     so that one is used as the customer id here.

CREATE OR REPLACE TABLE orders AS
WITH items AS (
    SELECT
        order_id,
        COUNT(*)           AS items_count,
        SUM(price)         AS items_value,
        SUM(freight_value) AS freight_value
    FROM raw_order_items
    GROUP BY order_id
),

payments AS (
    SELECT
        order_id,
        SUM(payment_value)        AS payment_value,
        MAX(payment_installments) AS installments
    FROM raw_order_payments
    GROUP BY order_id
),

-- an order can be paid in more than one way (for example a voucher + a credit card):
-- the main payment type is the one that paid the biggest part of the order
payment_types AS (
    SELECT
        order_id,
        payment_type,
        ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY payment_value DESC, payment_sequential) AS payment_rank
    FROM raw_order_payments
),

reviews AS (
    SELECT
        order_id,
        review_score,
        ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY review_answer_timestamp DESC, review_id) AS review_rank
    FROM raw_order_reviews
),

clean_orders AS (
    SELECT
        o.order_id,
        c.customer_unique_id                               AS customer_id,
        c.customer_state,
        o.order_status,
        o.order_purchase_timestamp,
        CAST(o.order_purchase_timestamp AS DATE)           AS purchase_date,
        i.items_count,
        ROUND(i.items_value, 2)                            AS items_value,
        ROUND(i.freight_value, 2)                          AS freight_value,
        ROUND(i.items_value + i.freight_value, 2)          AS order_value,
        ROUND(p.payment_value, 2)                          AS payment_value,
        REPLACE(pt.payment_type, '_', ' ')                 AS payment_type,
        p.installments,
        -- delivery time in days, from the purchase to the customer's door
        DATE_DIFF('day', CAST(o.order_purchase_timestamp AS DATE),
                         CAST(o.order_delivered_customer_date AS DATE))  AS delivery_days,
        -- days after the date promised to the customer (negative = earlier than promised)
        DATE_DIFF('day', CAST(o.order_estimated_delivery_date AS DATE),
                         CAST(o.order_delivered_customer_date AS DATE))  AS days_late,
        r.review_score
    FROM raw_orders AS o
    JOIN raw_customers AS c   ON c.customer_id = o.customer_id
    JOIN items AS i           ON i.order_id = o.order_id
    LEFT JOIN payments AS p   ON p.order_id = o.order_id
    LEFT JOIN payment_types AS pt ON pt.order_id = o.order_id AND pt.payment_rank = 1
    LEFT JOIN reviews AS r    ON r.order_id = o.order_id AND r.review_rank = 1
    WHERE o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp <  '2018-09-01'
      AND o.order_status NOT IN ('canceled', 'unavailable')
)

SELECT
    order_id,
    customer_id,
    customer_state,
    order_status,
    purchase_date,
    items_count,
    items_value,
    freight_value,
    order_value,
    payment_value,
    payment_type,
    installments,
    delivery_days,
    days_late,
    CASE
        WHEN days_late IS NULL THEN 'Not delivered'
        WHEN days_late <= 0    THEN 'On time'
        WHEN days_late <= 3    THEN '1-3 days late'
        WHEN days_late <= 7    THEN '4-7 days late'
        ELSE '8+ days late'
    END AS delivery_status,
    -- a number used to sort the delivery status in the right order in charts
    CASE
        WHEN days_late IS NULL THEN 5
        WHEN days_late <= 0    THEN 1
        WHEN days_late <= 3    THEN 2
        WHEN days_late <= 7    THEN 3
        ELSE 4
    END AS delivery_status_order,
    review_score,
    -- 1 = the customer's first order, 2 = the second one, ... (two orders at the same second are ordered by order_id)
    ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY order_purchase_timestamp, order_id) AS customer_order_number
FROM clean_orders
ORDER BY purchase_date, order_id;
