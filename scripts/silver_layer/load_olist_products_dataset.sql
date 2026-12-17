/* 
=============================================================
   silver_products_load.sql
===============================================================
   Loads silver.olist_products_dataset from bronze.olist_products_dataset.
   - Column typo fixed in bronze first (sp_rename):
       product_name_lenght        -> product_name_length
       product_description_lenght -> product_description_length
   - product_weight_g = 0 -> NULL (4 rows, cama_mesa_banho; weight unknown).
   - Kept as is: 610 products with no category (and NULL name/desc/photos),
     2 rows with no weight or size, 1 heavy product (40,425 g).
   Run silver_products_checks.sql before (on bronze) to see these issues.
============================================================= 
*/

TRUNCATE TABLE silver.olist_products_dataset;
INSERT INTO silver.olist_products_dataset
(
	product_id,
	product_category_name,
	product_name_length,
	product_description_length,
	product_photos_qty,
	product_weight_g,
	product_length_cm,
	product_height_cm,
	product_width_cm
)
SELECT 
	product_id,
	NULLIF(TRIM(product_category_name), '') AS product_category_name, -- blank or spaces -> NULL,
	product_name_length,
	product_description_length,
	product_photos_qty,
	NULLIF(product_weight_g, 0) AS product_weight_g, -- 0 g is not a real weight -> NULL
	product_length_cm,
	product_height_cm,
	product_width_cm
FROM bronze.olist_products_dataset;
