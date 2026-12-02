-- Creamos la dimension para las competiciones

CREATE OR REPLACE TABLE SILVER.DIM_COMPETICION AS
SELECT
    NULLIF(TRIM(COMPETITION_ID), '')                        AS id_competicion,
    INITCAP(REPLACE(NULLIF(TRIM(NAME), ''), '-', ' '))      AS nombre,
    NULLIF(TRIM(TYPE), '')                                  AS tipo,
    NULLIF(TRIM(SUB_TYPE), '')                              AS subtipo,
    NULLIF(TRIM(COUNTRY_NAME), '')                          AS pais,
    NULLIF(TRIM(CONFEDERATION), '')                         AS confederacion,
    INITCAP(REPLACE(NULLIF(TRIM(NAME), ''), '-', ' '))
        || COALESCE(' (' || NULLIF(TRIM(COUNTRY_NAME), '') || ')', '') AS etiqueta
FROM RAW.COMPETITIONS
WHERE NULLIF(TRIM(COMPETITION_ID), '') IS NOT NULL
QUALIFY ROW_NUMBER() OVER (PARTITION BY COMPETITION_ID ORDER BY COMPETITION_ID) = 1;

SELECT * FROM SILVER.DIM_COMPETICION LIMIT 5;