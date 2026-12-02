-- Creamos la dimension para las competiciones

CREATE OR REPLACE TABLE SILVER.DIM_COMPETICION AS
SELECT
    id_competicion,
    nombre,
    tipo,
    subtipo,
    pais,
    confederacion,
    nombre || COALESCE(' (' || pais || ')', '') AS etiqueta
FROM (
    SELECT
        NULLIF(TRIM(COMPETITION_ID), '')                   AS id_competicion,
        INITCAP(REPLACE(NULLIF(TRIM(NAME), ''), '-', ' ')) AS nombre,
        NULLIF(TRIM(TYPE), '')                             AS tipo,
        NULLIF(TRIM(SUB_TYPE), '')                         AS subtipo,
        NULLIF(TRIM(COUNTRY_NAME), '')                     AS pais,
        NULLIF(TRIM(CONFEDERATION), '')                    AS confederacion
    FROM RAW.COMPETITIONS

    UNION ALL

    -- Competiciones que aparecen en APPEARANCES pero no en COMPETITIONS
    SELECT 'POCP', 'Taça De Portugal',    'domestic_cup',  'domestic_cup',       'Portugal', 'europa'
    UNION ALL
    SELECT 'CGB',  'Efl Cup',             'domestic_cup',  'league_cup',         'England',  'europa'
    UNION ALL
    SELECT 'KLUB', 'Fifa Club World Cup', 'international_cup', 'club_world_cup', NULL,       NULL
    UNION ALL
    SELECT 'UKRS', 'Ukrainian Super Cup', 'domestic_cup',  'domestic_super_cup', 'Ukraine',  'europa'
)
WHERE id_competicion IS NOT NULL
QUALIFY ROW_NUMBER() OVER (PARTITION BY id_competicion ORDER BY id_competicion) = 1;