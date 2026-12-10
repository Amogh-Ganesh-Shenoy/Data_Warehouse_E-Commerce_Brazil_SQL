/*
===============================================================================
Quality Checks: silver.olist_order_items_dataset
===============================================================================
Purpose: Checks Silver order items after the load: duplicate/null keys,
         32-char hex ids, item numbering, shipping_limit_date range,
         price/freight values, and orphan items (no matching order).
Usage:   Run after the Silver order_items load. Most checks expect 0 rows;
         the MIN/MAX queries are for review.
===============================================================================
*/

-- Check: order_id, order_item_id (together they form the key)
-- Duplicates of the key: expect 0 rows
SELECT 
order_id, 
order_item_id, 
COUNT(*) AS cnt
FROM  silver.olist_order_items_dataset
GROUP BY order_id, order_item_id
HAVING COUNT(*) > 1;

-- Check: order_id, order_item_id
-- Nulls in key: expect 0 rows
SELECT * 
FROM  silver.olist_order_items_dataset
WHERE order_id IS NULL OR order_item_id IS NULL;

-- Checks: order_id, product_id, seller_id 
-- Nulls, spaces, wrong length, non-hex characters: expect 0 rows
SELECT 
order_id, 
product_id, 
seller_id
FROM  silver.olist_order_items_dataset
WHERE product_id IS NULL OR seller_id IS NULL
   OR LEN(order_id) != 32 OR LEN(product_id) != 32 OR LEN(seller_id) != 32
   OR order_id   LIKE '%[^0-9a-f]%'
   OR product_id LIKE '%[^0-9a-f]%'
   OR seller_id  LIKE '%[^0-9a-f]%';

-- Check: order_item_id 
-- Item numbers should start at 1 and be positive
SELECT 
MIN(order_item_id) AS min_item, 
MAX(order_item_id) AS max_item
FROM  silver.olist_order_items_dataset;

-- Check: shipping_limit_date
-- Nulls, and dates outside the dataset range (2016-2018)
-- 2020 given as max date
SELECT * 
FROM  silver.olist_order_items_dataset
WHERE shipping_limit_date IS NULL
   OR shipping_limit_date < '2016-01-01'
   OR shipping_limit_date > '2020-12-31';

-- Check: Price and Freight Value
-- Nulls, negatives, zero price: expect 0 rows
SELECT * 
FROM  silver.olist_order_items_dataset
WHERE price IS NULL OR freight_value IS NULL
   OR price <= 0 OR freight_value < 0;

-- Range check to spot outliers
SELECT 
MIN(price) AS min_price, 
MAX(price) AS max_price,
MIN(freight_value) AS min_freight, 
MAX(freight_value) AS max_freight
FROM  silver.olist_order_items_dataset;

-- Check:links to other tables 
-- Items whose order does not exist in orders: expect 0 rows
SELECT oi.order_id
FROM  silver.olist_order_items_dataset AS oi
LEFT JOIN  silver.olist_orders_dataset AS o 
ON oi.order_id = o.order_id
WHERE o.order_id IS NULL;

