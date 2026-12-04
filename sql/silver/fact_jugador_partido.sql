CREATE OR REPLACE TABLE SILVER.FACT_JUGADOR_PARTIDO AS
WITH base AS (
  SELECT
    TRY_TO_NUMBER(a.game_id)         AS id_partido,
    TRY_TO_DATE(a.date)              AS fecha,
    TRY_TO_NUMBER(a.player_id)       AS id_jugador,
    TRY_TO_NUMBER(a.player_club_id)  AS id_club,
    TRY_TO_NUMBER(g.home_club_id)    AS id_club_local,
    TRY_TO_NUMBER(g.away_club_id)    AS id_club_visitante,
    a.competition_id                 AS id_competicion,
    TRY_TO_NUMBER(g.season)          AS id_temporada,
    TRY_TO_NUMBER(g.home_club_goals) AS goles_local,
    TRY_TO_NUMBER(g.away_club_goals) AS goles_visitante,
    TRY_TO_NUMBER(a.minutes_played)  AS minutos_jugados,
    TRY_TO_NUMBER(a.goals)           AS goles,
    TRY_TO_NUMBER(a.assists)         AS asistencias,
    TRY_TO_NUMBER(a.yellow_cards)    AS amarillas,
    TRY_TO_NUMBER(a.red_cards)       AS rojas
  FROM RAW.APPEARANCES a
  JOIN RAW.GAMES g
    ON TRY_TO_NUMBER(g.game_id) = TRY_TO_NUMBER(a.game_id)
)
SELECT
  id_partido,
  fecha,
  id_jugador,
  id_club,
  id_club_local,
  id_club_visitante,
  id_competicion,
  id_temporada,
  CASE
    WHEN goles_local IS NULL OR goles_visitante IS NULL THEN NULL
    WHEN goles_local = goles_visitante THEN 'E'
    WHEN (id_club = id_club_local     AND goles_local     > goles_visitante)
      OR (id_club = id_club_visitante AND goles_visitante > goles_local)     THEN 'V'
    ELSE 'D'
  END AS resultado,
  minutos_jugados,
  goles,
  asistencias,
  amarillas,
  rojas,
  ROUND(
    LEAST(10, GREATEST(1,
      6.0
      + (goles * 0.5 + asistencias * 0.35) * IFF(minutos_jugados < 45, 0.5, 1.0)
      - IFF(amarillas = 2 AND rojas = 0, 2.0, amarillas * 0.5 + rojas * 2.0)
    ))
  , 2) AS nota_partido
FROM base;

-- ===============================================
-- Añadimos los clubes que faltaban
-- ===============================================

INSERT INTO SILVER.DIM_CLUB (id_club, nombre, tipo_equipo)  
WITH equipos AS (
  SELECT TRY_TO_NUMBER(home_club_id) AS id_club, home_club_name AS nombre
  FROM RAW.GAMES
  WHERE TRY_TO_NUMBER(game_id) IN (SELECT id_partido FROM SILVER.FACT_JUGADOR_PARTIDO)
  UNION ALL
  SELECT TRY_TO_NUMBER(away_club_id), away_club_name
  FROM RAW.GAMES
  WHERE TRY_TO_NUMBER(game_id) IN (SELECT id_partido FROM SILVER.FACT_JUGADOR_PARTIDO)
)
SELECT
  id_club,
  COALESCE(NULLIF(TRIM(MAX(nombre)), ''), 'Sin nombre (' || id_club || ')'),
  IFF(id_club IN (13313, 15229), 'Selección', 'Club')
FROM equipos e
WHERE NOT EXISTS (SELECT 1 FROM SILVER.DIM_CLUB d WHERE d.id_club = e.id_club)
GROUP BY id_club;


