/* =============================================================
   silver_orders_load.sql
   Loads silver.olist_orders_dataset from bronze.olist_orders_dataset.
   - All dates are kept exactly as in the source (no changes, no NULLing).
   - New INT column date_issue_flag marks the date problems found
     (add it once first: ALTER TABLE silver.olist_orders_dataset ADD date_issue_flag INT;)
       0 = no date problem
       1 = carrier date before approval            (~1,193 rows)
       2 = carrier date before purchase            (166 rows)
       3 = customer delivery before carrier pickup (23 rows)
       4 = delivered but never approved            (14 rows)
       5 = delivered but no delivery date          (8 rows)
       6 = canceled but has a delivery date        (6 rows)
     One number per row: CASE stops at the first rule that is true.
   - Orders with no items (775) are kept; handled in Gold.
   Run silver_orders_checks.sql afterwards.
   ============================================================= */

TRUNCATE TABLE silver.olist_orders_dataset;
INSERT INTO silver.olist_orders_dataset
(
	order_id,
	customer_id,
	order_status,
	order_purchase_timestamp,
	order_approved_at,
	order_delivered_carrier_date,
	order_delivered_customer_date,
	order_estimated_delivery_date,
	date_issue_flag
)
SELECT
	order_id,
	customer_id,
	order_status,
	order_purchase_timestamp,
	order_approved_at,
	order_delivered_carrier_date,
	order_delivered_customer_date,
	order_estimated_delivery_date,
	CASE
		WHEN order_delivered_carrier_date < order_purchase_timestamp THEN 2 -- 2 = carrier date before purchase (166 rows); checked first, worst case
		WHEN order_delivered_carrier_date < order_approved_at THEN 1 -- 1 = carrier date before approval (about 1,193 rows left after flag 2)
		WHEN order_delivered_customer_date < order_delivered_carrier_date THEN 3  -- 3 = customer delivery before carrier pickup (23 rows)
		WHEN order_status = 'delivered' AND order_approved_at IS NULL THEN 4 -- 4 = delivered but never approved (14 rows)
		WHEN order_status = 'delivered' AND order_delivered_customer_date IS NULL THEN 5 -- 5 = delivered but no delivery date (8 rows)
		WHEN order_status = 'canceled' AND order_delivered_customer_date IS NOT NULL THEN 6 -- 6 = cancelled but has delivery date (6 rows)
		ELSE 0 -- 0 = no date problem
	END AS date_issue_flag
FROM bronze.olist_orders_dataset;
