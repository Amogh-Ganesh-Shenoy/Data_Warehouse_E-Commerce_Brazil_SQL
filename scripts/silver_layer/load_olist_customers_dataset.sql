/* 
=============================================================
silver.olist_customers_datset Load
=========================================================
   Loads silver.olist_customers_dataset from bronze.olist_customers_dataset.
   - TRIM on every column.
   - City fix uses the official list (bronze.municipios + bronze.estados),
     same method as silver_geolocation_load.sql:
       1. Give every official city its state code (join on codigo_uf).
       2. Build a match key on BOTH sides: lowercase, no accents, no spaces,
          hyphens or apostrophes. The key is used ONLY to compare names.
       3. If the keys and the state match, store the official name (nome).
          If not, keep the trimmed raw city from bronze.
   Run silver_customers_checks.sql afterwards.
   ============================================================= 
*/

TRUNCATE TABLE silver.olist_customers_dataset;
WITH official AS (
    SELECT m.nome, e.uf,
        REPLACE(REPLACE(REPLACE(
            TRANSLATE(LOWER(m.nome), N'áàâãäéèêëíìîïóòôõöúùûüçñ', N'aaaaaeeeeiiiiooooouuuucn'),
            ' ', ''), '-', ''), '''', '') AS match_key
    FROM bronze.municipios AS m
    INNER JOIN bronze.estados AS e 
    ON m.codigo_uf = e.codigo_uf
)
INSERT INTO silver.olist_customers_dataset
(customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, customer_state)
SELECT
    TRIM(c.customer_id),
    TRIM(c.customer_unique_id),
    TRIM(c.customer_zip_code_prefix),
    ISNULL(o.nome, TRIM(c.customer_city)) AS customer_city,
    TRIM(c.customer_state)
FROM bronze.olist_customers_dataset AS c
LEFT JOIN official AS o
ON  REPLACE(REPLACE(REPLACE(
            TRANSLATE(LOWER(TRIM(c.customer_city)), N'áàâãäéèêëíìîïóòôõöúùûüçñ', N'aaaaaeeeeiiiiooooouuuucn'),
            ' ', ''), '-', ''), '''', '') = o.match_key
AND TRIM(c.customer_state) = o.uf;
