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