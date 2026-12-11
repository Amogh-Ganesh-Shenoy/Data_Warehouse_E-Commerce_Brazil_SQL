/*
===============================================================================
Load Script: Bronze -> Silver (olist_order_payments_dataset)
===============================================================================
Purpose: Loads order payments from bronze into silver.
Transformations:
    - payment_type: 'not_defined' set to NULL (3 rows).
    - payment_installments: values below 1 set to NULL (2 rows).
    - payment_value: kept as-is. 0 values are vouchers, which is valid.
Source:  bronze.olist_order_payments_dataset
Note:    Truncates silver first, so rerunning does not duplicate rows.
===============================================================================
*/
TRUNCATE TABLE silver.olist_order_payments_dataset;
INSERT INTO silver.olist_order_payments_dataset
(
	order_id,
	payment_sequential,
	payment_type,
	payment_installments,
	payment_value
)
SELECT 
	order_id,
	payment_sequential,
	CASE WHEN payment_type = 'not_defined' THEN NULL 
		 ELSE payment_type
	END AS payment_type,
	CASE WHEN payment_installments < 1 THEN NULL
		 ELSE payment_installments
	END AS payment_installments,
	payment_value
FROM bronze.olist_order_payments_dataset

