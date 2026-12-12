/* 
=============================================================
   silver_customers_checks.sql
============================================================
   Quality checks for silver.olist_customers_dataset
   (run after silver_customers_load.sql).
   Per column: nulls, unwanted spaces, length/format, duplicates.
   City: compared to the official list (bronze.municipios + bronze.estados).
   Joins: customers vs silver orders and silver geolocation.
   Expected: no rows, except the city match and missing geo zips (few rows).
   ============================================================= 
*/

--Check: Customer_id
--Nulls, unwanted spaces, length 32, only 0-9 a-f
--Desired Output: No rows
SELECT customer_id
FROM  silver.olist_customers_dataset
WHERE customer_id IS NULL
   OR customer_id != TRIM(customer_id)
   OR LEN(customer_id) != 32
   OR customer_id LIKE '%[^0-9a-f]%'   -- [^...] = any character NOT in the list

--Check: Customer_id
--Duplicates
--Desired Output: No rows
SELECT customer_id, COUNT(*) AS n
FROM  silver.olist_customers_dataset
GROUP BY customer_id
HAVING COUNT(*) > 1

--Check: customer_unique_id
--Nulls, unwanted spaces, length 32, only 0-9 a-f
--Desired Output: No rows
SELECT customer_unique_id
FROM  silver.olist_customers_dataset
WHERE customer_unique_id IS NULL
   OR customer_unique_id != TRIM(customer_unique_id)
   OR LEN(customer_unique_id) != 32
   OR customer_unique_id LIKE '%[^0-9a-f]%'

--Check: customer_zip_code_prefix
--Nulls, unwanted spaces, length 5, digits only
--Desired Output: No rows
SELECT customer_zip_code_prefix
FROM  silver.olist_customers_dataset
WHERE customer_zip_code_prefix IS NULL
   OR customer_zip_code_prefix != TRIM(customer_zip_code_prefix)
   OR LEN(customer_zip_code_prefix) != 5
   OR customer_zip_code_prefix LIKE '%[^0-9]%'

--Check: customer_city
--Nulls, unwanted spaces
--Desired Output: No rows
SELECT customer_city
FROM  silver.olist_customers_dataset
WHERE customer_city IS NULL
   OR customer_city != TRIM(customer_city)

--Check: customer_city
--City matches official list (municipios/estados stay bronze)
--Desired Output: Few rows; unmatched cities kept raw
SELECT customer_city, customer_state, COUNT(*) AS n
FROM  silver.olist_customers_dataset AS c
WHERE NOT EXISTS (
    SELECT 1
    FROM  bronze.municipios AS m
    INNER JOIN  bronze.estados AS e
        ON m.codigo_uf = e.codigo_uf
    WHERE m.nome = c.customer_city
      AND e.uf = c.customer_state
)
GROUP BY customer_city, customer_state
ORDER BY n DESC

--Check: customer_state
--Nulls, unwanted spaces, 2 upper-case letters
--Desired Output: No rows
SELECT customer_state
FROM  silver.olist_customers_dataset
WHERE customer_state IS NULL
   OR customer_state != TRIM(customer_state)
   OR LEN(customer_state) != 2
   OR customer_state != UPPER(customer_state)

--Check: Joins
--Every customer_id should exist in orders
--Desired Output: order_customer_count = 0
SELECT
COUNT(c.customer_id) AS customer_count,
COUNT(o.customer_id) AS order_customer_count
FROM  silver.olist_customers_dataset AS c
LEFT JOIN  silver.olist_orders_dataset AS o
ON c.customer_id = o.customer_id
WHERE o.customer_id IS NULL

--Check: Joins
--Customer zips missing from geolocation
--Desired Output: Few rows; each missing zip listed once
--LEFT JOIN keeps all customers; WHERE keeps only the ones with no geo match
SELECT DISTINCT
c.customer_zip_code_prefix
FROM  silver.olist_customers_dataset AS c
LEFT JOIN  silver.olist_geolocation_dataset AS g
ON c.customer_zip_code_prefix = g.geolocation_zip_code_prefix
WHERE g.geolocation_zip_code_prefix IS NULL
