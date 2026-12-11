/*
===============================================================================
Quality Checks: silver.olist_order_payments_dataset
===============================================================================
Purpose: Checks Silver payments after the load: duplicate/null keys,
         32-char hex order_id, sequence numbering, payment types,
         installments, payment values, and orphan payments.
Expected (after load): payment_type NULL = 3 rows (was 'not_defined');
         payment_installments NULL = 2 rows (was 0).
Note:    The orphan check needs silver.olist_orders_dataset loaded first;
         until then it flags every payment.
Usage:   Run after the Silver payments load. Most checks expect 0 rows.
===============================================================================
*/

-- Check: order_id, payment_sequential
-- Duplicate key: expect 0 rows
SELECT 
  order_id, 
  payment_sequential, 
  COUNT(*) AS cnt
FROM  silver.olist_order_payments_dataset
GROUP BY order_id, payment_sequential
HAVING COUNT(*) > 1;

-- Check: order_id
-- Nulls, wrong length, non-hex id: expect 0 rows
SELECT order_id
FROM  silver.olist_order_payments_dataset
WHERE order_id IS NULL
   OR LEN(order_id) != 32
   OR order_id LIKE '%[^0-9a-f]%';

-- Check: payment_sequential 
-- Should start at 1 and be positive
SELECT 
  MIN(payment_sequential) AS min_seq, 
  MAX(payment_sequential) AS max_seq
FROM  silver.olist_order_payments_dataset;

-- Check: payment_type
-- See every value and how often it appears
-- Expect a NULL group of 3 rows (was 'not_defined')
SELECT 
  payment_type, 
  COUNT(*) AS cnt
FROM  silver.olist_order_payments_dataset
GROUP BY payment_type
ORDER BY cnt DESC;

-- Check: payment_installments 
-- Nulls or below 1: expect 2 rows (set to NULL by the load, were 0)
SELECT * 
FROM  silver.olist_order_payments_dataset
WHERE payment_installments IS NULL OR payment_installments < 1;

-- Check: payment_value
-- Nulls or negatives: expect 0 rows
SELECT * 
FROM  silver.olist_order_payments_dataset
WHERE payment_value IS NULL OR payment_value < 0;

-- Check: payment_value
-- Zero payments, to review: expect voucher = 6, NULL type = 3
SELECT 
  payment_type, 
  COUNT(*) AS cnt
FROM  silver.olist_order_payments_dataset
WHERE payment_value = 0
GROUP BY payment_type;

-- Check: links to other tables
-- Payments whose order does not exist in orders: expect 0 rows
-- (run after silver orders is loaded)
SELECT p.order_id
FROM  silver.olist_order_payments_dataset AS p
LEFT JOIN  silver.olist_orders_dataset AS o 
ON p.order_id = o.order_id
WHERE o.order_id IS NULL;
