-- 1. Fact en silver
CREATE OR REPLACE TABLE SILVER.FACT_VALOR_MERCADO AS
SELECT
    v.player_id            AS id_jugador,
    t.id_temporada         AS id_temporada,
    v.market_value_in_eur  AS valor_mercado_eur,
    v.date                 AS fecha_valoracion
FROM RAW.PLAYER_VALUATIONS v
INNER JOIN SILVER.DIM_TEMPORADA t
        ON v.date BETWEEN t.fecha_inicio AND t.fecha_fin
INNER JOIN SILVER.DIM_JUGADOR j
        ON v.player_id = j.id_jugador
WHERE v.market_value_in_eur > 0
QUALIFY ROW_NUMBER() OVER (
            PARTITION BY v.player_id, t.id_temporada
            ORDER BY v.date DESC
        ) = 1;

-- 1. Valoraciones cuya fecha no cae en ninguna temporada (esperado: 0)
--    Si sale distinto de 0, hay que añadir esas temporadas (por ejemplo 2000 o 2002) a DIM_TEMPORADA
SELECT COUNT(*) AS valoraciones_sin_temporada,
       MIN(v.date) AS desde, MAX(v.date) AS hasta
FROM RAW.PLAYER_VALUATIONS v
LEFT JOIN SILVER.DIM_TEMPORADA t
       ON v.date BETWEEN t.fecha_inicio AND t.fecha_fin
WHERE t.id_temporada IS NULL;

-- 2. Duplicados jugador + temporada en la fact (esperado: 0 filas)
SELECT id_jugador, id_temporada, COUNT(*) AS veces
FROM SILVER.FACT_VALOR_MERCADO
GROUP BY id_jugador, id_temporada
HAVING COUNT(*) > 1;

-- 3. Filas de la fact frente a combinaciones jugador-temporada de origen
--    (esperado: diferencia 0, o como mucho 1 si el jugador 60096 solo tenía esa valoración de 0 en 2008)
SELECT
    (SELECT COUNT(*) FROM SILVER.FACT_VALOR_MERCADO) AS filas_fact,
    (SELECT COUNT(*) FROM (
        SELECT DISTINCT v.player_id, t.id_temporada
        FROM RAW.PLAYER_VALUATIONS v
        INNER JOIN SILVER.DIM_TEMPORADA t
                ON v.date BETWEEN t.fecha_inicio AND t.fecha_fin
    )) AS combinaciones_origen;