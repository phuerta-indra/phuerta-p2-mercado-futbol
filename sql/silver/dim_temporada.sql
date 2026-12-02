CREATE OR REPLACE TABLE SILVER.DIM_TEMPORADA AS
SELECT
    t.temporada                                                     AS id_temporada,
    t.temporada::STRING || '/' || RIGHT((t.temporada + 1)::STRING, 2) AS nombre,
    t.temporada                                                     AS anio_inicio,
    (FLOOR(t.temporada / 10) * 10)::STRING || 's'                   AS decada,
    DATE_FROM_PARTS(t.temporada, 7, 1)                              AS fecha_inicio,
    DATE_FROM_PARTS(t.temporada + 1, 6, 30)                         AS fecha_fin,
    (t.temporada = MAX(t.temporada) OVER ())                        AS es_ultima
FROM (
    SELECT TRY_TO_NUMBER(SEASON::STRING) AS temporada
    FROM RAW.GAMES
    UNION
    SELECT CASE WHEN MONTH(TRY_TO_DATE(DATE::STRING)) >= 7
                THEN YEAR(TRY_TO_DATE(DATE::STRING))
                ELSE YEAR(TRY_TO_DATE(DATE::STRING)) - 1 END
    FROM RAW.PLAYER_VALUATIONS
) AS t
WHERE t.temporada IS NOT NULL;

