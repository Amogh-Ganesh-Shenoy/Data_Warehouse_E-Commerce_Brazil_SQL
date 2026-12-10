/*
===============================================================================
Load Script: Bronze -> Silver (olist_order_items_dataset)
===============================================================================
Purpose: Loads order items from bronze into silver.
Transformations:
    - None on values. Checks found no issues to fix.
    - shipping_limit_date is stored as DATETIME2(0) by the Silver table
      (whole seconds, no trailing zeros).
Source:  bronze.olist_order_items_dataset
Note:    Truncates silver first, so rerunning does not duplicate rows.
===============================================================================
*/

TRUNCATE TABLE silver.olist_order_items_dataset;   -- empty the table before loading
INSERT INTO silver.olist_order_items_dataset
(
order_id,
order_item_id,
product_id,
seller_id,
shipping_limit_date,
price,
freight_value
)
SELECT
order_id,
order_item_id,
product_id,
seller_id,
shipping_limit_date ,
price,
freight_value
FROM bronze.olist_order_items_dataset

