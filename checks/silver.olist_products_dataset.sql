/* 
=============================================================
   silver_products_checks.sql
=============================================================
   Quality checks on bronze.olist_products_dataset, run BEFORE
   the Silver load, to find what silver_products_load.sql must fix.
   - Key: product_id (NULLs, spaces, length 32, hex only, duplicates).
   - product_category_name: NULLs, spaces, values with no translation.
   - Numbers: NULLs, 0 or negative values, outliers.
   - Joins: products never sold (not in order_items).
   Uses the fixed column names product_name_length and
   product_description_length (renamed in bronze with sp_rename).
   "Desired Output" counts come from profiling the source CSV
   (32,951 rows).
============================================================= 
*/

--Check: product_id
--Nulls, unwanted spaces, length 32, only 0-9 a-f
--Desired Output: No rows
SELECT product_id
FROM   bronze.olist_products_dataset
WHERE product_id IS NULL
	  OR product_id != TRIM(product_id)
	  OR LEN(product_id) != 32
	  OR product_id LIKE '%[^0-9a-f]%'

--Check: product_id
--Duplicates
--Desired Output: No rows
SELECT
	product_id,
	COUNT(*) AS n
FROM   bronze.olist_products_dataset
GROUP BY product_id
HAVING COUNT(*) > 1

--Check: product_category_name
--Nulls or blanks
--Desired Output: null + blank = 610 (BULK INSERT usually loads empty fields as NULL); fix in Silver with NULLIF(TRIM(...),'')
SELECT
	SUM(CASE WHEN product_category_name IS NULL THEN 1 ELSE 0 END) AS null_category,
	SUM(CASE WHEN product_category_name = ''     THEN 1 ELSE 0 END) AS blank_category
FROM   bronze.olist_products_dataset

--Check: product_category_name
--Unwanted spaces, upper case
--Desired Output: No rows
SELECT product_category_name
FROM   bronze.olist_products_dataset
WHERE product_category_name != TRIM(product_category_name)
   OR product_category_name != LOWER(product_category_name)

--Check: product_category_name
--Categories with no English translation
--Desired Output: 2 rows (portateis_cozinha_e_preparadores_de_alimentos 10, pc_gamer 3); handled in Gold
SELECT
	p.product_category_name,
	COUNT(*) AS n
FROM   bronze.olist_products_dataset AS p
LEFT JOIN  bronze.product_category_name_translation AS t
	ON p.product_category_name = t.product_category_name
WHERE p.product_category_name IS NOT NULL
	  AND t.product_category_name IS NULL
GROUP BY p.product_category_name

--Check: name, description, photos
--Nulls
--Desired Output: 610 for each (same 610 rows with no category)
SELECT
	SUM(CASE WHEN product_name_length        IS NULL THEN 1 ELSE 0 END) AS null_name_length,
	SUM(CASE WHEN product_description_length IS NULL THEN 1 ELSE 0 END) AS null_description_length,
	SUM(CASE WHEN product_photos_qty         IS NULL THEN 1 ELSE 0 END) AS null_photos_qty
FROM   bronze.olist_products_dataset

--Check: weight and size
--Nulls
--Desired Output: 2 for each (2 products with no weight or size)
SELECT
	SUM(CASE WHEN product_weight_g  IS NULL THEN 1 ELSE 0 END) AS null_weight,
	SUM(CASE WHEN product_length_cm IS NULL THEN 1 ELSE 0 END) AS null_length,
	SUM(CASE WHEN product_height_cm IS NULL THEN 1 ELSE 0 END) AS null_height,
	SUM(CASE WHEN product_width_cm  IS NULL THEN 1 ELSE 0 END) AS null_width
FROM   bronze.olist_products_dataset

--Check: numbers
--Zero or negative values
--Desired Output: 4 rows, all product_weight_g = 0 (category cama_mesa_banho)
SELECT
	product_id,
	product_category_name,
	product_name_length,
	product_description_length,
	product_photos_qty,
	product_weight_g,
	product_length_cm,
	product_height_cm,
	product_width_cm
FROM   bronze.olist_products_dataset
WHERE product_name_length        <= 0
   OR product_description_length <= 0
   OR product_photos_qty         <= 0
   OR product_weight_g           <= 0
   OR product_length_cm          <= 0
   OR product_height_cm          <= 0
   OR product_width_cm           <= 0

--Check: numbers
--Range of every number (spot outliers)
--Desired Output: name 5-76 | description 4-3992 | photos 1-20 | weight 0-40425 | length 7-105 | height 2-105 | width 6-118
SELECT
	MIN(product_name_length)        AS min_name,
	MAX(product_name_length)        AS max_name,
	MIN(product_description_length) AS min_description,
	MAX(product_description_length) AS max_description,
	MIN(product_photos_qty)         AS min_photos,
	MAX(product_photos_qty)         AS max_photos,
	MIN(product_weight_g)           AS min_weight,
	MAX(product_weight_g)           AS max_weight,
	MIN(product_length_cm)          AS min_length,
	MAX(product_length_cm)          AS max_length,
	MIN(product_height_cm)          AS min_height,
	MAX(product_height_cm)          AS max_height,
	MIN(product_width_cm)           AS min_width,
	MAX(product_width_cm)           AS max_width
FROM   bronze.olist_products_dataset

--Check: product_weight_g
--Very heavy products (over 30 kg)
--Desired Output: 1 row (40,425 g); kept as is
SELECT
	product_id,
	product_category_name,
	product_weight_g
FROM   bronze.olist_products_dataset
WHERE product_weight_g > 30000

--Check: Joins
--Products never sold (not in order_items)
--Desired Output: No rows
SELECT p.product_id
FROM   bronze.olist_products_dataset AS p
LEFT JOIN  bronze.olist_order_items_dataset AS i
	ON p.product_id = i.product_id
WHERE i.product_id IS NULL
