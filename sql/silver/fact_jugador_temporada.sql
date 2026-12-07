CREATE OR REPLACE TABLE SILVER.FACT_JUGADOR_TEMPORADA AS
SELECT
    a.PLAYER_ID                              AS id_jugador,
    TRY_TO_NUMBER(g.SEASON::STRING)          AS id_temporada,
    a.PLAYER_CLUB_ID                         AS id_club,
    NULLIF(TRIM(a.COMPETITION_ID), '')       AS id_competicion,
    COUNT(*)                                 AS partidos,
    SUM(a.MINUTES_PLAYED)                    AS minutos,
    SUM(a.GOALS)                             AS goles,
    SUM(a.ASSISTS)                           AS asistencias,
    SUM(a.YELLOW_CARDS)                      AS amarillas,
    SUM(a.RED_CARDS)                         AS rojas
FROM RAW.APPEARANCES AS a
JOIN RAW.GAMES AS g
  ON a.GAME_ID = g.GAME_ID
GROUP BY 1, 2, 3, 4;


-- 1. Nueva columna en la fact de temporada
ALTER TABLE SILVER.FACT_JUGADOR_TEMPORADA ADD COLUMN score NUMBER(4,2);

-- 2. Rellenarla con la media de las notas por partido, al mismo grano
UPDATE SILVER.FACT_JUGADOR_TEMPORADA t
SET t.score = p.score
FROM (
    SELECT
        id_jugador, id_temporada, id_club, id_competicion,
        ROUND(AVG(nota_partido), 2) AS score
    FROM SILVER.FACT_JUGADOR_PARTIDO
    GROUP BY id_jugador, id_temporada, id_club, id_competicion
) p
WHERE t.id_jugador     = p.id_jugador
  AND t.id_temporada   = p.id_temporada
  AND t.id_club        = p.id_club
  AND t.id_competicion = p.id_competicion;

-- 3. Control: filas sin score (esperado: 0, o solo jugadores sin partidos en la fact de partidos)
SELECT COUNT(*) AS filas_sin_score
FROM SILVER.FACT_JUGADOR_TEMPORADA
WHERE score IS NULL;