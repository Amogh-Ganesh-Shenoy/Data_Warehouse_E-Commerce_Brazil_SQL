/*
===============================================================================
Quality Checks: silver.olist_geolocation_dataset
===============================================================================
Purpose: Checks Silver geolocation after the load: zip format, lat/lng
         nulls and Brazil bounds, city blanks/spaces, and the official
         city match (IBGE municipios + estados).
Expected (last run): 1,000,163 rows; 995,468 matched; 4,695 unmatched.
Usage:   Run after the Silver geolocation load.
===============================================================================
*/

-- Check: geolocation_zip_code_prefix
-- Nulls, spaces, length, digits only: expect 0 rows
SELECT geolocation_zip_code_prefix
FROM silver.olist_geolocation_dataset
WHERE geolocation_zip_code_prefix IS NULL
   OR LEN(geolocation_zip_code_prefix) != LEN(TRIM(geolocation_zip_code_prefix))
   OR LEN(geolocation_zip_code_prefix) != 5
   OR geolocation_zip_code_prefix LIKE '%[^0-9]%';

-- Check: geolocation_lat, geolocation_lng
-- Rows set to NULL by the load (coordinates were outside Brazil): review the count
SELECT COUNT(*) AS null_coordinate_rows
FROM silver.olist_geolocation_dataset
WHERE geolocation_lat IS NULL OR geolocation_lng IS NULL;

-- Check: geolocation_lat, geolocation_lng
-- Confirmation only: outside Brazil (lat -34 to 6, lng -74 to -28): expect 0 rows
SELECT *
FROM silver.olist_geolocation_dataset
WHERE geolocation_lat NOT BETWEEN -34 AND 6
   OR geolocation_lng NOT BETWEEN -74 AND -28;

-- Check: geolocation_city
-- Nulls, empty, trailing spaces: expect 0 rows
SELECT geolocation_city
FROM silver.olist_geolocation_dataset
WHERE geolocation_city IS NULL
   OR geolocation_city = ''
   OR LEN(geolocation_city) != LEN(TRIM(geolocation_city));

-- Check: geolocation_city, geolocation_state
-- CHECK 1: how many rows matched an official city
SELECT
    COUNT(*)                 AS total_rows,
    COUNT(o.nome)            AS matched_rows,
    COUNT(*) - COUNT(o.nome) AS not_matched_rows
FROM silver.olist_geolocation_dataset AS s
LEFT JOIN (
    SELECT m.nome, e.uf
    FROM bronze.municipios AS m
    INNER JOIN bronze.estados AS e
        ON m.codigo_uf = e.codigo_uf
) AS o
    ON  s.geolocation_city  = o.nome
    AND s.geolocation_state = o.uf;

-- Check: geolocation_city, geolocation_state
-- CHECK 2: which cities did not match, most common first
SELECT s.geolocation_city, s.geolocation_state, COUNT(*) AS row_count
FROM silver.olist_geolocation_dataset AS s
LEFT JOIN (
    SELECT m.nome, e.uf
    FROM bronze.municipios AS m
    INNER JOIN bronze.estados AS e
        ON m.codigo_uf = e.codigo_uf
) AS o
    ON  s.geolocation_city  = o.nome
    AND s.geolocation_state = o.uf
WHERE o.nome IS NULL
GROUP BY s.geolocation_city, s.geolocation_state
ORDER BY row_count DESC;
