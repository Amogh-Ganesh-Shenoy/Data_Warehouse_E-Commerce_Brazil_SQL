/*
===============================================================================
Load Script: Bronze -> Silver (olist_geolocation_dataset)
===============================================================================
Purpose:
    Loads cleaned geolocation rows from bronze into silver.
Transformations:
    - Lat/lng: kept only inside Brazil's bounds (lat -34 to 6,
      lng -74 to -28). Values outside become NULL.
    - City: replaced with the official IBGE name (e.g. 'São Paulo').
      Match is on a key (lowercase, no accents, no spaces, hyphens or
      apostrophes) plus the same state.
    - Unmatched cities (~0.5%, districts, old spellings, junk) keep
      their raw bronze name.
Sources:
    bronze.olist_geolocation_dataset, bronze.municipios, bronze.estados
Result (last run):
    1,000,163 rows loaded; 995,468 matched (99.53%); 4,695 unmatched.
===============================================================================
*/
TRUNCATE TABLE silver.olist_geolocation_dataset
WITH official_city AS (                                  -- official city list with its state code
    SELECT
        m.nome,                                     -- official name, e.g. 'São Paulo'
        e.uf,                                       -- state code, e.g. 'SP'
        REPLACE(REPLACE(REPLACE(                    -- 3) remove spaces, hyphens, apostrophes
            TRANSLATE(LOWER(m.nome),                -- 1) lowercase  2) swap accented letters
                N'áàâãäéèêëíìîïóòôõöúùûüçñ',
                N'aaaaaeeeeiiiiooooouuuucn'),
            ' ', ''), '-', ''), '''', '') AS match_key   -- e.g. 'saopaulo'
    FROM bronze.municipios AS m
    INNER JOIN bronze.estados AS e
        ON m.codigo_uf = e.codigo_uf                -- same state number -> get the state code
)


INSERT INTO silver.olist_geolocation_dataset
(
    geolocation_zip_code_prefix,
    geolocation_lat,
    geolocation_lng,
    geolocation_city,
    geolocation_state
)
SELECT
    g.geolocation_zip_code_prefix,
    CASE WHEN g.geolocation_lat BETWEEN -34 AND 6
          AND g.geolocation_lng BETWEEN -74 AND -28
         THEN g.geolocation_lat
         ELSE NULL
    END AS geolocation_lat,                         -- NULL when outside Brazil
    CASE WHEN g.geolocation_lat BETWEEN -34 AND 6
          AND g.geolocation_lng BETWEEN -74 AND -28
         THEN g.geolocation_lng
         ELSE NULL
    END AS geolocation_lng,                         -- NULL when outside Brazil
    ISNULL(o.nome, g.geolocation_city) AS geolocation_city,   -- official name, or raw city if no match
    g.geolocation_state
FROM bronze.olist_geolocation_dataset AS g
LEFT JOIN official_city AS o                                -- LEFT JOIN keeps rows with no match
    ON  REPLACE(REPLACE(REPLACE(                    -- same match key, built from the bronze city
            TRANSLATE(LOWER(g.geolocation_city),
                N'áàâãäéèêëíìîïóòôõöúùûüçñ',
                N'aaaaaeeeeiiiiooooouuuucn'),
            ' ', ''), '-', ''), '''', '') = o.match_key
    AND g.geolocation_state = o.uf;                 -- and the same state
