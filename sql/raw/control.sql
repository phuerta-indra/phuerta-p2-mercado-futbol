-- =====================================================================
-- 01_checks.sql  |  Controles de calidad sobre RAW (12 tablas)
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1) Conteo de filas por tabla (comparar con el CSV de origen)
-- ---------------------------------------------------------------------
SELECT 'appearances'       AS tabla, COUNT(*) AS filas FROM RAW.APPEARANCES       UNION ALL
SELECT 'clubs',                      COUNT(*)          FROM RAW.CLUBS             UNION ALL
SELECT 'club_games',                 COUNT(*)          FROM RAW.CLUB_GAMES        UNION ALL
SELECT 'competitions',               COUNT(*)          FROM RAW.COMPETITIONS      UNION ALL
SELECT 'countries',                  COUNT(*)          FROM RAW.COUNTRIES         UNION ALL
SELECT 'games',                      COUNT(*)          FROM RAW.GAMES             UNION ALL
SELECT 'game_events',                COUNT(*)          FROM RAW.GAME_EVENTS       UNION ALL
SELECT 'game_lineups',               COUNT(*)          FROM RAW.GAME_LINEUPS      UNION ALL
SELECT 'national_teams',             COUNT(*)          FROM RAW.NATIONAL_TEAMS    UNION ALL
SELECT 'players',                    COUNT(*)          FROM RAW.PLAYERS           UNION ALL
SELECT 'player_valuations',          COUNT(*)          FROM RAW.PLAYER_VALUATIONS UNION ALL
SELECT 'transfers',                  COUNT(*)          FROM RAW.TRANSFERS;

-- ---------------------------------------------------------------------
-- 2) Duplicados por clave (filas sobrantes = total - distintas; debe ser 0)
--    Claves compuestas con SELECT DISTINCT, que trata los NULL como iguales
-- ---------------------------------------------------------------------
SELECT 'appearances' AS tabla, 'appearance_id' AS clave,
       COUNT(*) - COUNT(DISTINCT appearance_id) AS duplicados FROM RAW.APPEARANCES UNION ALL
SELECT 'clubs', 'club_id',
       COUNT(*) - COUNT(DISTINCT club_id)                     FROM RAW.CLUBS UNION ALL
SELECT 'club_games', 'game_id, club_id',
       COUNT(*) - (SELECT COUNT(*) FROM (SELECT DISTINCT game_id, club_id FROM RAW.CLUB_GAMES))
                                                              FROM RAW.CLUB_GAMES UNION ALL
SELECT 'competitions', 'competition_id',
       COUNT(*) - COUNT(DISTINCT competition_id)              FROM RAW.COMPETITIONS UNION ALL
SELECT 'countries', 'country_id',
       COUNT(*) - COUNT(DISTINCT country_id)                  FROM RAW.COUNTRIES UNION ALL
SELECT 'games', 'game_id',
       COUNT(*) - COUNT(DISTINCT game_id)                     FROM RAW.GAMES UNION ALL
SELECT 'game_events', 'game_event_id',
       COUNT(*) - COUNT(DISTINCT game_event_id)               FROM RAW.GAME_EVENTS UNION ALL
SELECT 'game_lineups', 'game_lineups_id',
       COUNT(*) - COUNT(DISTINCT game_lineups_id)             FROM RAW.GAME_LINEUPS UNION ALL
SELECT 'national_teams', 'national_team_id',
       COUNT(*) - COUNT(DISTINCT national_team_id)            FROM RAW.NATIONAL_TEAMS UNION ALL
SELECT 'players', 'player_id',
       COUNT(*) - COUNT(DISTINCT player_id)                   FROM RAW.PLAYERS UNION ALL
SELECT 'player_valuations', 'player_id, date',
       COUNT(*) - (SELECT COUNT(*) FROM (SELECT DISTINCT player_id, date FROM RAW.PLAYER_VALUATIONS))
                                                              FROM RAW.PLAYER_VALUATIONS UNION ALL
SELECT 'transfers', 'player_id, transfer_date, from_club_id, to_club_id',
       COUNT(*) - (SELECT COUNT(*) FROM (SELECT DISTINCT player_id, transfer_date, from_club_id, to_club_id FROM RAW.TRANSFERS))
                                                              FROM RAW.TRANSFERS;

-- ---------------------------------------------------------------------
-- 3) Nulos en claves (debe ser 0)
-- ---------------------------------------------------------------------
SELECT 'appearances' AS tabla, COUNT_IF(appearance_id IS NULL OR game_id IS NULL OR player_id IS NULL) AS claves_nulas FROM RAW.APPEARANCES UNION ALL
SELECT 'clubs',                COUNT_IF(club_id IS NULL)                         FROM RAW.CLUBS UNION ALL
SELECT 'club_games',           COUNT_IF(game_id IS NULL OR club_id IS NULL)      FROM RAW.CLUB_GAMES UNION ALL
SELECT 'competitions',         COUNT_IF(competition_id IS NULL)                  FROM RAW.COMPETITIONS UNION ALL
SELECT 'countries',            COUNT_IF(country_id IS NULL)                      FROM RAW.COUNTRIES UNION ALL
SELECT 'games',                COUNT_IF(game_id IS NULL OR competition_id IS NULL) FROM RAW.GAMES UNION ALL
SELECT 'game_events',          COUNT_IF(game_event_id IS NULL OR game_id IS NULL) FROM RAW.GAME_EVENTS UNION ALL
SELECT 'game_lineups',         COUNT_IF(game_lineups_id IS NULL OR game_id IS NULL OR player_id IS NULL) FROM RAW.GAME_LINEUPS UNION ALL
SELECT 'national_teams',       COUNT_IF(national_team_id IS NULL)                FROM RAW.NATIONAL_TEAMS UNION ALL
SELECT 'players',              COUNT_IF(player_id IS NULL)                       FROM RAW.PLAYERS UNION ALL
SELECT 'player_valuations',    COUNT_IF(player_id IS NULL OR date IS NULL)       FROM RAW.PLAYER_VALUATIONS UNION ALL
SELECT 'transfers',            COUNT_IF(player_id IS NULL OR transfer_date IS NULL) FROM RAW.TRANSFERS;

-- ---------------------------------------------------------------------
-- 4) Tipos: valores que NO se podrán convertir en SILVER (debe ser 0 o explicable)
-- ---------------------------------------------------------------------
SELECT 'appearances' AS tabla, 'date' AS columna, 'DATE' AS tipo,
       COUNT_IF(date IS NOT NULL AND TRY_TO_DATE(date) IS NULL) AS invalidos FROM RAW.APPEARANCES UNION ALL
SELECT 'appearances', 'goals',          'NUMBER', COUNT_IF(goals IS NOT NULL          AND TRY_TO_NUMBER(goals) IS NULL)          FROM RAW.APPEARANCES UNION ALL
SELECT 'appearances', 'assists',        'NUMBER', COUNT_IF(assists IS NOT NULL        AND TRY_TO_NUMBER(assists) IS NULL)        FROM RAW.APPEARANCES UNION ALL
SELECT 'appearances', 'minutes_played', 'NUMBER', COUNT_IF(minutes_played IS NOT NULL AND TRY_TO_NUMBER(minutes_played) IS NULL) FROM RAW.APPEARANCES UNION ALL
SELECT 'appearances', 'yellow_cards',   'NUMBER', COUNT_IF(yellow_cards IS NOT NULL   AND TRY_TO_NUMBER(yellow_cards) IS NULL)   FROM RAW.APPEARANCES UNION ALL
SELECT 'appearances', 'red_cards',      'NUMBER', COUNT_IF(red_cards IS NOT NULL      AND TRY_TO_NUMBER(red_cards) IS NULL)      FROM RAW.APPEARANCES UNION ALL
SELECT 'games', 'date',                 'DATE',   COUNT_IF(date IS NOT NULL           AND TRY_TO_DATE(date) IS NULL)             FROM RAW.GAMES UNION ALL
SELECT 'games', 'season',               'NUMBER', COUNT_IF(season IS NOT NULL         AND TRY_TO_NUMBER(season) IS NULL)         FROM RAW.GAMES UNION ALL
SELECT 'games', 'attendance',           'NUMBER', COUNT_IF(attendance IS NOT NULL     AND TRY_TO_NUMBER(attendance) IS NULL)     FROM RAW.GAMES UNION ALL
SELECT 'game_events', 'date',           'DATE',   COUNT_IF(date IS NOT NULL           AND TRY_TO_DATE(date) IS NULL)             FROM RAW.GAME_EVENTS UNION ALL
SELECT 'game_lineups', 'date',          'DATE',   COUNT_IF(date IS NOT NULL           AND TRY_TO_DATE(date) IS NULL)             FROM RAW.GAME_LINEUPS UNION ALL
SELECT 'players', 'date_of_birth',      'DATE',   COUNT_IF(date_of_birth IS NOT NULL  AND TRY_TO_DATE(date_of_birth) IS NULL)    FROM RAW.PLAYERS UNION ALL
SELECT 'players', 'contract_expiration_date', 'DATE', COUNT_IF(contract_expiration_date IS NOT NULL AND TRY_TO_DATE(contract_expiration_date) IS NULL) FROM RAW.PLAYERS UNION ALL
SELECT 'players', 'height_in_cm',       'NUMBER', COUNT_IF(height_in_cm IS NOT NULL   AND TRY_TO_NUMBER(height_in_cm) IS NULL)   FROM RAW.PLAYERS UNION ALL
SELECT 'players', 'market_value_in_eur','NUMBER', COUNT_IF(market_value_in_eur IS NOT NULL AND TRY_TO_NUMBER(market_value_in_eur) IS NULL) FROM RAW.PLAYERS UNION ALL
SELECT 'player_valuations', 'date',     'DATE',   COUNT_IF(date IS NOT NULL           AND TRY_TO_DATE(date) IS NULL)             FROM RAW.PLAYER_VALUATIONS UNION ALL
SELECT 'player_valuations', 'market_value_in_eur', 'NUMBER', COUNT_IF(market_value_in_eur IS NOT NULL AND TRY_TO_NUMBER(market_value_in_eur) IS NULL) FROM RAW.PLAYER_VALUATIONS UNION ALL
SELECT 'transfers', 'transfer_date',    'DATE',   COUNT_IF(transfer_date IS NOT NULL  AND TRY_TO_DATE(transfer_date) IS NULL)    FROM RAW.TRANSFERS UNION ALL
SELECT 'transfers', 'transfer_fee',     'NUMBER', COUNT_IF(transfer_fee IS NOT NULL   AND TRY_TO_NUMBER(transfer_fee) IS NULL)   FROM RAW.TRANSFERS;

-- ---------------------------------------------------------------------
-- 5) Integridad referencial: filas "huérfanas" (informativo, para decidir en SILVER)
-- ---------------------------------------------------------------------
SELECT 'appearances.player_id -> players' AS relacion, COUNT(*) AS huerfanos
FROM RAW.APPEARANCES a LEFT JOIN RAW.PLAYERS p ON a.player_id = p.player_id
WHERE a.player_id IS NOT NULL AND p.player_id IS NULL UNION ALL
SELECT 'appearances.game_id -> games', COUNT(*)
FROM RAW.APPEARANCES a LEFT JOIN RAW.GAMES g ON a.game_id = g.game_id
WHERE a.game_id IS NOT NULL AND g.game_id IS NULL UNION ALL
SELECT 'appearances.competition_id -> competitions', COUNT(*)
FROM RAW.APPEARANCES a LEFT JOIN RAW.COMPETITIONS c ON a.competition_id = c.competition_id
WHERE a.competition_id IS NOT NULL AND c.competition_id IS NULL UNION ALL
SELECT 'appearances.player_club_id -> clubs', COUNT(*)
FROM RAW.APPEARANCES a LEFT JOIN RAW.CLUBS c ON a.player_club_id = c.club_id
WHERE a.player_club_id IS NOT NULL AND c.club_id IS NULL UNION ALL
SELECT 'player_valuations.player_id -> players', COUNT(*)
FROM RAW.PLAYER_VALUATIONS v LEFT JOIN RAW.PLAYERS p ON v.player_id = p.player_id
WHERE v.player_id IS NOT NULL AND p.player_id IS NULL UNION ALL
SELECT 'players.current_club_id -> clubs', COUNT(*)
FROM RAW.PLAYERS p LEFT JOIN RAW.CLUBS c ON p.current_club_id = c.club_id
WHERE p.current_club_id IS NOT NULL AND c.club_id IS NULL UNION ALL
SELECT 'games.competition_id -> competitions', COUNT(*)
FROM RAW.GAMES g LEFT JOIN RAW.COMPETITIONS c ON g.competition_id = c.competition_id
WHERE g.competition_id IS NOT NULL AND c.competition_id IS NULL;

-- ---------------------------------------------------------------------
-- 6) Exploración para decidir reglas de SILVER
-- ---------------------------------------------------------------------
-- 6a) Temporadas disponibles y rango de fechas de cada una
SELECT season, COUNT(*) AS partidos, MIN(date) AS desde, MAX(date) AS hasta
FROM RAW.GAMES GROUP BY season ORDER BY season;

-- 6b) Tipos de competición (para decidir qué se incluye: ligas, copas, selecciones...)
SELECT type, sub_type, COUNT(*) AS competiciones
FROM RAW.COMPETITIONS GROUP BY type, sub_type ORDER BY competiciones DESC;


-- Duplicados: un jugador por partido
SELECT game_id, player_id, COUNT(*) AS n
FROM RAW.APPEARANCES
GROUP BY game_id, player_id
HAVING COUNT(*) > 1
LIMIT 20;

-- Partidos duplicados en GAMES
SELECT game_id, COUNT(*) AS n
FROM RAW.GAMES
GROUP BY game_id
HAVING COUNT(*) > 1;

-- Huérfanos de apariciones (una fila por tipo)
SELECT 'partido' AS tipo, COUNT(*) AS n
FROM RAW.APPEARANCES a
WHERE NOT EXISTS (SELECT 1 FROM RAW.GAMES g WHERE g.game_id = a.game_id)
UNION ALL
SELECT 'jugador', COUNT(*)
FROM RAW.APPEARANCES a
WHERE NOT EXISTS (SELECT 1 FROM RAW.PLAYERS p WHERE p.player_id = a.player_id)
UNION ALL
SELECT 'club', COUNT(*)
FROM RAW.APPEARANCES a
WHERE NOT EXISTS (SELECT 1 FROM SILVER.DIM_CLUB club WHERE club.id_club = a.player_club_id)
UNION ALL
SELECT 'competicion', COUNT(*)
FROM RAW.APPEARANCES a
WHERE NOT EXISTS (SELECT 1 FROM SILVER.DIM_COMPETICION c WHERE c.id_competicion = a.competition_id);

-- Valores raros en las medidas
SELECT
  COUNT(*) AS filas,
  COUNT_IF(TRY_TO_NUMBER(minutes_played) IS NULL) AS minutos_nulos,
  COUNT_IF(TRY_TO_NUMBER(minutes_played) < 0)     AS minutos_negativos,
  COUNT_IF(TRY_TO_NUMBER(minutes_played) > 120)   AS minutos_mas_120,
  COUNT_IF(TRY_TO_NUMBER(goals) IS NULL)          AS goles_nulos,
  COUNT_IF(TRY_TO_NUMBER(yellow_cards) > 1)       AS dos_amarillas_o_mas,
  COUNT_IF(TRY_TO_NUMBER(red_cards) > 1)          AS rojas_mas_1
FROM RAW.APPEARANCES;

-- ¿Los 2 huérfanos son el jugador 380365?
SELECT player_id, COUNT(*) AS apariciones
FROM RAW.APPEARANCES a
WHERE NOT EXISTS (SELECT 1 FROM SILVER.DIM_JUGADOR p WHERE p.id_jugador = a.player_id)
GROUP BY player_id;

-- Las 3 filas con más de 120 minutos
SELECT game_id, player_id, minutes_played, date
FROM RAW.APPEARANCES
WHERE minutes_played > 120;

-- Cómo se combinan amarillas y rojas
SELECT yellow_cards, red_cards, COUNT(*) AS n
FROM RAW.APPEARANCES
GROUP BY yellow_cards, red_cards
ORDER BY yellow_cards, red_cards;