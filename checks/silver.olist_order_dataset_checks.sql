/* =============================================================
   silver_orders_checks.sql
   Quality checks for silver.olist_orders_dataset.
   Run after silver_orders_load.sql.
   - Keys: order_id and customer_id (NULLs, spaces, length 32, hex only, duplicates).
   - order_status: clean text and list of values.
   - Dates: NULLs, range, wrong order, valid format, delivered/canceled rules.
   - date_issue_flag: counts per flag (0-6), should match the load header.
   - Joins: orders without a customer, orders without items.
   Known source issues are KEPT in Silver (dates not changed);
   "Desired Output" shows the expected counts for those checks.
   ============================================================= */

--Check: order_id
--Nulls, unwanted spaces, length 32, only 0-9 a-f
--Desired Output: No rows
SELECT order_id
FROM   silver.olist_orders_dataset
WHERE order_id IS NULL 
	  OR order_id != TRIM(order_id)
	  OR LEN(order_id) != 32
	  OR order_id LIKE '%[^0-9a-f]%'

--Check: order_id
--Duplicates
--Desired Output: No rows
SELECT 
	order_id, 
	COUNT(*) AS n
FROM   silver.olist_orders_dataset
GROUP BY order_id
HAVING COUNT(*) > 1
   
--Check: customer_id
--Nulls, unwanted spaces, length 32, only 0-9 a-f
--Desired Output: No rows
SELECT 
	customer_id
FROM   silver.olist_orders_dataset
WHERE customer_id IS NULL
	  OR customer_id != TRIM(customer_id)
	  OR LEN(customer_id) != 32
	  OR customer_id LIKE '%[^0-9a-f]%'

--Check: customer_id
--Duplicates (each customer_id belongs to 1 order in Olist)
--Desired Output: No rows
SELECT 
	customer_id, 
	COUNT(*) AS n
FROM   silver.olist_orders_dataset
GROUP BY customer_id
HAVING COUNT(*) > 1

--Check: order_status
--Nulls, unwanted spaces, upper case
--Desired Output: No rows
SELECT order_status
FROM   silver.olist_orders_dataset
WHERE order_status IS NULL
   OR order_status != TRIM(order_status)
   OR order_status != LOWER(order_status)

--Check: order_status
--List of statuses
--Desired Output: delivered, shipped, canceled, unavailable, invoiced, processing, created, approved
SELECT 
	order_status, 
	COUNT(*) AS n
FROM   silver.olist_orders_dataset
GROUP BY order_status
ORDER BY n DESC

--Check: order_purchase_timestamp
--Nulls
--Desired Output: No rows
SELECT 
	order_purchase_timestamp
FROM   silver.olist_orders_dataset
WHERE order_purchase_timestamp IS NULL

--Check: dates
--Range of every date (spot dates far in the past or future)
--Desired Output: roughly 2016 to 2018
SELECT
	MIN(order_purchase_timestamp)      AS min_purchase,      
	MAX(order_purchase_timestamp)      AS max_purchase,
	MIN(order_approved_at)             AS min_approved,      
	MAX(order_approved_at)             AS max_approved,
	MIN(order_delivered_carrier_date)  AS min_carrier,       
	MAX(order_delivered_carrier_date)  AS max_carrier,
	MIN(order_delivered_customer_date) AS min_delivered,     
	MAX(order_delivered_customer_date) AS max_delivered,
	MIN(order_estimated_delivery_date) AS min_estimated,     
	MAX(order_estimated_delivery_date) AS max_estimated
FROM   silver.olist_orders_dataset

--Check: dates
--Dates in the wrong order (each step should come after purchase / carrier)
--Desired Output: 1,382 rows (kept as is, marked by date_issue_flag 1, 2, 3)
SELECT 
	order_id, 
	order_purchase_timestamp, 
	order_approved_at,
	order_delivered_carrier_date, 
	order_delivered_customer_date
FROM   silver.olist_orders_dataset
WHERE order_approved_at < order_purchase_timestamp 
	OR order_delivered_carrier_date < order_approved_at 
	OR order_delivered_carrier_date < order_purchase_timestamp
	OR order_delivered_customer_date < order_purchase_timestamp 
	OR order_delivered_customer_date < order_delivered_carrier_date

--Check: dates
--Text that is not a valid date (blank counts as NULL, not bad)
--Desired Output: No rows
SELECT 
	order_id, 
	order_purchase_timestamp, 
	order_approved_at,
	order_delivered_carrier_date, 
	order_delivered_customer_date, 
	order_estimated_delivery_date
FROM   silver.olist_orders_dataset
WHERE (order_purchase_timestamp IS NOT NULL AND TRY_CAST(order_purchase_timestamp AS DATETIME2(0)) IS NULL)
   OR (order_approved_at IS NOT NULL AND TRY_CAST(order_approved_at AS DATETIME2(0)) IS NULL)
   OR (order_delivered_carrier_date  IS NOT NULL AND TRY_CAST(order_delivered_carrier_date AS DATETIME2(0)) IS NULL)
   OR (order_delivered_customer_date IS NOT NULL AND TRY_CAST(order_delivered_customer_date AS DATETIME2(0)) IS NULL)
   OR (order_estimated_delivery_date IS NOT NULL AND TRY_CAST(order_estimated_delivery_date AS DATETIME2(0)) IS NULL)

--Check: dates
--Count how many rows break each order rule
--Desired Output: 166, 1359, 23, 0 (kept as is)
SELECT
	SUM(CASE WHEN order_delivered_carrier_date  < order_purchase_timestamp THEN 1 ELSE 0 END) AS carrier_before_purchase,
	SUM(CASE WHEN order_delivered_carrier_date  < order_approved_at THEN 1 ELSE 0 END) AS carrier_before_approved,
	SUM(CASE WHEN order_delivered_customer_date < order_delivered_carrier_date THEN 1 ELSE 0 END) AS customer_before_carrier,
	SUM(CASE WHEN order_estimated_delivery_date < order_purchase_timestamp THEN 1 ELSE 0 END) AS estimate_before_purchase
FROM   silver.olist_orders_dataset

--Check: order_approved_at
--Delivered orders that were never approved
--Desired Output: 14 rows (kept as is, date_issue_flag 4)
SELECT 
	order_id, 
	order_status, 
	order_purchase_timestamp, 
	order_approved_at
FROM   silver.olist_orders_dataset
WHERE order_status = 'delivered' AND order_approved_at IS NULL

--Check: order_delivered_customer_date
--Delivered orders with no delivery date
--Desired Output: 8 rows (kept as is, date_issue_flag 5)
SELECT 
	order_id, 
	order_status, 
	order_delivered_customer_date
FROM   silver.olist_orders_dataset
WHERE order_status = 'delivered' AND order_delivered_customer_date IS NULL

--Check: order_delivered_customer_date
--Not-delivered orders that HAVE a delivery date
--Desired Output: 6 rows, all canceled (kept as is, date_issue_flag 6)
SELECT 
	order_id, 
	order_status, 
	order_delivered_customer_date
FROM   silver.olist_orders_dataset
WHERE order_status != 'delivered' AND order_delivered_customer_date IS NOT NULL

--Check: date_issue_flag
--Rows per flag value
--Desired Output: 0 = 98,031 | 1 = 1,193 | 2 = 166 | 3 = 23 | 4 = 14 | 5 = 8 | 6 = 6
SELECT 
	date_issue_flag, 
	COUNT(*) AS n
FROM   silver.olist_orders_dataset
GROUP BY date_issue_flag
ORDER BY date_issue_flag

--Check: Joins
--Every order has a customer
--Desired Output: No rows
SELECT o.order_id
FROM   silver.olist_orders_dataset AS o
LEFT JOIN  silver.olist_customers_dataset AS c
	ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL

--Check: Joins
--Orders without items
--Desired Output: 775 rows (canceled 164, created 5, invoiced 2, shipped 1, unavailable 603); handled in Gold
SELECT 
	o.order_status, 
	COUNT(*) AS n
FROM   silver.olist_orders_dataset AS o
LEFT JOIN  silver.olist_order_items_dataset AS i
	ON o.order_id = i.order_id
WHERE i.order_id IS NULL
GROUP BY o.order_status
