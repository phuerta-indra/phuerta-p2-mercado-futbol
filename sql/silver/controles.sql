/* ============================================================
   CONTROLES DE CALIDAD - CAPA SILVER (modelo en estrella)
   Cada consulta indica el resultado esperado.
   ============================================================ */


/* ------------------------------------------------------------
   0. TIPOS DE DATOS
   Revisa que los ids y las medidas sean NUMBER (no VARCHAR)
   y que los ids sean del mismo tipo en hechos y dimensiones.
   ------------------------------------------------------------ */
DESCRIBE TABLE SILVER.DIM_JUGADOR; -- Hay que hacer los id numeros
DESCRIBE TABLE SILVER.DIM_CLUB; -- Hay que hacer los id numeros
DESCRIBE TABLE SILVER.DIM_COMPETICION; -- Hay que hacer los id numeros
DESCRIBE TABLE SILVER.DIM_TEMPORADA;
DESCRIBE TABLE SILVER.FACT_JUGADOR_TEMPORADA; -- Revisar los floats por si tienen que ser enteros


/* ============================================================
   1. DIM_JUGADOR
   ============================================================ */

-- 1.1 Clave única: los dos números deben coincidir
SELECT COUNT(*) AS filas, COUNT(DISTINCT id_jugador) AS ids_distintos
FROM SILVER.DIM_JUGADOR;

-- 1.2 Claves nulas. ESPERADO: 0
SELECT COUNT(*) AS ids_nulos
FROM SILVER.DIM_JUGADOR
WHERE id_jugador IS NULL;

-- 1.3 Jugadores de APPEARANCES sin ficha en la dimensión. ESPERADO: 0
-- (si no es 0, habrá claves huérfanas en el hecho)
SELECT COUNT(DISTINCT a.PLAYER_ID) AS jugadores_huerfanos
FROM RAW.APPEARANCES a
LEFT JOIN SILVER.DIM_JUGADOR d ON a.PLAYER_ID = d.id_jugador
WHERE d.id_jugador IS NULL;

-- 1.4 Valores posibles de las categorías (busca variantes de escritura)
SELECT posicion, COUNT(*) AS n FROM SILVER.DIM_JUGADOR GROUP BY posicion ORDER BY n DESC;
SELECT subposicion, COUNT(*) AS n FROM SILVER.DIM_JUGADOR GROUP BY subposicion ORDER BY n DESC;
SELECT pie,      COUNT(*) AS n FROM SILVER.DIM_JUGADOR GROUP BY pie      ORDER BY n DESC;

-- 1.5 Rangos razonables de altura y fecha de nacimiento
-- ESPERADO: altura entre ~150 y ~210, fechas plausibles
SELECT MIN(altura_cm) AS altura_min, MAX(altura_cm) AS altura_max,
       MIN(fecha_nacimiento) AS nac_min, MAX(fecha_nacimiento) AS nac_max
FROM SILVER.DIM_JUGADOR;

-- 1.6 Cobertura de nulos en columnas clave de negocio (informativo)
SELECT COUNT(*) AS total,
       COUNT_IF(nombre IS NULL)        AS sin_nombre,
       COUNT_IF(posicion IS NULL)      AS sin_posicion,
       COUNT_IF(nacionalidad IS NULL)  AS sin_nacionalidad,
       COUNT_IF(fecha_nacimiento IS NULL) AS sin_fecha_nac
FROM SILVER.DIM_JUGADOR;


/* ============================================================
   2. DIM_CLUB
   ============================================================ */

-- 2.1 Clave única: los dos números deben coincidir
SELECT COUNT(*) AS filas, COUNT(DISTINCT id_club) AS ids_distintos
FROM SILVER.DIM_CLUB;

-- 2.2 Claves nulas. ESPERADO: 0
SELECT COUNT(*) AS ids_nulos
FROM SILVER.DIM_CLUB
WHERE id_club IS NULL;

-- 2.3 Clubes de APPEARANCES sin ficha en la dimensión. ESPERADO: 0
-- (CLUBS solo recoge ligas principales: puede haber casos)
SELECT COUNT(DISTINCT a.PLAYER_CLUB_ID) AS clubes_huerfanos
FROM RAW.APPEARANCES a
LEFT JOIN SILVER.DIM_CLUB d ON a.PLAYER_CLUB_ID = d.id_club
WHERE d.id_club IS NULL;

-- 2.4 Ver cuáles son los clubes huérfanos y cuántas apariciones pierden
SELECT a.PLAYER_CLUB_ID, COUNT(*) AS apariciones
FROM RAW.APPEARANCES a
LEFT JOIN SILVER.DIM_CLUB d ON a.PLAYER_CLUB_ID = d.id_club
WHERE d.id_club IS NULL
GROUP BY a.PLAYER_CLUB_ID
ORDER BY apariciones DESC;

-- 2.5 Aforo del estadio: debe ser numérico y razonable (informativo)
SELECT MIN(aforo_estadio) AS aforo_min, MAX(aforo_estadio) AS aforo_max,
       COUNT_IF(aforo_estadio IS NULL) AS sin_aforo
FROM SILVER.DIM_CLUB;


/* ============================================================
   3. DIM_COMPETICION
   ============================================================ */

-- 3.1 Clave única: los dos números deben coincidir
SELECT COUNT(*) AS filas, COUNT(DISTINCT id_competicion) AS ids_distintos
FROM SILVER.DIM_COMPETICION;

-- 3.2 Claves nulas. ESPERADO: 0
SELECT COUNT(*) AS ids_nulos
FROM SILVER.DIM_COMPETICION
WHERE id_competicion IS NULL;

-- 3.3 Competiciones de APPEARANCES sin ficha en la dimensión. ESPERADO: 0
SELECT DISTINCT a.COMPETITION_ID AS competicion_huerfana
FROM RAW.APPEARANCES a
LEFT JOIN SILVER.DIM_COMPETICION d ON a.COMPETITION_ID = d.id_competicion
WHERE d.id_competicion IS NULL;

-- 3.4 Nombres repetidos (decide si la etiqueta es necesaria)
-- Si devuelve filas, mantén la columna "etiqueta"
SELECT nombre, COUNT(*) AS veces
FROM SILVER.DIM_COMPETICION
GROUP BY nombre
HAVING COUNT(*) > 1;

-- 3.5 Etiquetas repetidas. ESPERADO: 0 filas
SELECT etiqueta, COUNT(*) AS veces
FROM SILVER.DIM_COMPETICION
GROUP BY etiqueta
HAVING COUNT(*) > 1;

-- 3.6 Valores posibles de tipo (los que usarás como filtro en Power BI)
SELECT tipo, COUNT(*) AS n
FROM SILVER.DIM_COMPETICION
GROUP BY tipo
ORDER BY n DESC;


/* ============================================================
   4. DIM_TEMPORADA
   ============================================================ */

-- 4.1 Clave única: los dos números deben coincidir
SELECT COUNT(*) AS filas, COUNT(DISTINCT id_temporada) AS ids_distintos
FROM SILVER.DIM_TEMPORADA;

-- 4.2 Sin huecos entre temporadas: "filas" debe ser igual a "esperadas"
SELECT MIN(id_temporada) AS desde, MAX(id_temporada) AS hasta,
       COUNT(*) AS filas,
       MAX(id_temporada) - MIN(id_temporada) + 1 AS esperadas
FROM SILVER.DIM_TEMPORADA;

-- 4.3 Temporadas de GAMES que no están en la dimensión. ESPERADO: 0
SELECT COUNT(*) AS temporadas_huerfanas
FROM (SELECT DISTINCT TRY_TO_NUMBER(SEASON::STRING) AS t FROM RAW.GAMES) g
LEFT JOIN SILVER.DIM_TEMPORADA d ON g.t = d.id_temporada
WHERE d.id_temporada IS NULL;

-- 4.4 Una única temporada marcada como última. ESPERADO: 1
SELECT COUNT_IF(es_ultima) AS temporadas_ultima
FROM SILVER.DIM_TEMPORADA;


/* ============================================================
   5. FACT_JUGADOR_TEMPORADA
   ============================================================ */

-- 5.1 Grano: combinaciones duplicadas. ESPERADO: 0
SELECT COUNT(*) AS combinaciones_duplicadas
FROM (
    SELECT id_jugador, id_temporada, id_club, id_competicion
    FROM SILVER.FACT_JUGADOR_TEMPORADA
    GROUP BY 1, 2, 3, 4
    HAVING COUNT(*) > 1
);

-- 5.2 Claves nulas en el hecho. ESPERADO: todo 0
-- (los nulos romperían el grano y dejarían filas sin dimensión)
SELECT COUNT_IF(id_jugador    IS NULL) AS jugador_nulo,
       COUNT_IF(id_temporada  IS NULL) AS temporada_nula,
       COUNT_IF(id_club       IS NULL) AS club_nulo,
       COUNT_IF(id_competicion IS NULL) AS competicion_nula
FROM SILVER.FACT_JUGADOR_TEMPORADA;

-- 5.3 Apariciones perdidas por el JOIN con GAMES. ESPERADO: 0
SELECT COUNT(*) AS apariciones_sin_partido
FROM RAW.APPEARANCES a
LEFT JOIN RAW.GAMES g ON a.GAME_ID = g.GAME_ID
WHERE g.GAME_ID IS NULL;

-- 5.4 Las sumas coinciden con el origen. ESPERADO: todas las diferencias = 0
SELECT
    (SELECT COUNT(*)              FROM RAW.APPEARANCES) - (SELECT SUM(partidos)    FROM SILVER.FACT_JUGADOR_TEMPORADA) AS dif_partidos,
    (SELECT SUM(MINUTES_PLAYED)   FROM RAW.APPEARANCES) - (SELECT SUM(minutos)     FROM SILVER.FACT_JUGADOR_TEMPORADA) AS dif_minutos,
    (SELECT SUM(GOALS)            FROM RAW.APPEARANCES) - (SELECT SUM(goles)       FROM SILVER.FACT_JUGADOR_TEMPORADA) AS dif_goles,
    (SELECT SUM(ASSISTS)          FROM RAW.APPEARANCES) - (SELECT SUM(asistencias) FROM SILVER.FACT_JUGADOR_TEMPORADA) AS dif_asistencias,
    (SELECT SUM(YELLOW_CARDS)     FROM RAW.APPEARANCES) - (SELECT SUM(amarillas)   FROM SILVER.FACT_JUGADOR_TEMPORADA) AS dif_amarillas,
    (SELECT SUM(RED_CARDS)        FROM RAW.APPEARANCES) - (SELECT SUM(rojas)       FROM SILVER.FACT_JUGADOR_TEMPORADA) AS dif_rojas;

-- 5.5 Claves huérfanas frente a cada dimensión. ESPERADO: 0 en las cuatro
SELECT 'jugador' AS dimension, COUNT(*) AS huerfanas
FROM SILVER.FACT_JUGADOR_TEMPORADA f
LEFT JOIN SILVER.DIM_JUGADOR d ON f.id_jugador = d.id_jugador
WHERE d.id_jugador IS NULL
UNION ALL
SELECT 'club', COUNT(*)
FROM SILVER.FACT_JUGADOR_TEMPORADA f
LEFT JOIN SILVER.DIM_CLUB d ON f.id_club = d.id_club
WHERE d.id_club IS NULL
UNION ALL
SELECT 'competicion', COUNT(*)
FROM SILVER.FACT_JUGADOR_TEMPORADA f
LEFT JOIN SILVER.DIM_COMPETICION d ON f.id_competicion = d.id_competicion
WHERE d.id_competicion IS NULL
UNION ALL
SELECT 'temporada', COUNT(*)
FROM SILVER.FACT_JUGADOR_TEMPORADA f
LEFT JOIN SILVER.DIM_TEMPORADA d ON f.id_temporada = d.id_temporada
WHERE d.id_temporada IS NULL;

-- 5.6 Valores imposibles en las medidas. ESPERADO: todo 0
SELECT COUNT_IF(minutos < 0)      AS minutos_negativos,
       COUNT_IF(goles < 0)        AS goles_negativos,
       COUNT_IF(asistencias < 0)  AS asistencias_negativas,
       COUNT_IF(partidos <= 0)    AS partidos_no_positivos
FROM SILVER.FACT_JUGADOR_TEMPORADA;

-- 5.7 Cobertura: temporadas presentes en el hecho (informativo)
SELECT MIN(id_temporada) AS desde, MAX(id_temporada) AS hasta,
       COUNT(DISTINCT id_temporada) AS temporadas
FROM SILVER.FACT_JUGADOR_TEMPORADA;


-- ==================================================
--  Controles para fact jugador partido
-- ==================================================

-- Grano: debe devolver 0 filas
SELECT id_partido, id_jugador, COUNT(*) AS n
FROM SILVER.FACT_JUGADOR_PARTIDO
GROUP BY id_partido, id_jugador
HAVING COUNT(*) > 1;

-- Claves sin ficha en las dimensiones (jugador y competición deberían dar 0;
-- local y visitante pueden dar clubes por completar en DIM_CLUB)
SELECT 'jugador' AS tipo, COUNT(*) AS n
FROM SILVER.FACT_JUGADOR_PARTIDO f
WHERE NOT EXISTS (SELECT 1 FROM SILVER.DIM_JUGADOR d WHERE d.id_jugador = f.id_jugador)
UNION ALL
SELECT 'club', COUNT(*)
FROM SILVER.FACT_JUGADOR_PARTIDO f
WHERE NOT EXISTS (SELECT 1 FROM SILVER.DIM_CLUB d WHERE d.id_club = f.id_club)
UNION ALL
SELECT 'club_local', COUNT(*)
FROM SILVER.FACT_JUGADOR_PARTIDO f
WHERE NOT EXISTS (SELECT 1 FROM SILVER.DIM_CLUB d WHERE d.id_club = f.id_club_local)
UNION ALL
SELECT 'club_visitante', COUNT(*)
FROM SILVER.FACT_JUGADOR_PARTIDO f
WHERE NOT EXISTS (SELECT 1 FROM SILVER.DIM_CLUB d WHERE d.id_club = f.id_club_visitante)
UNION ALL
SELECT 'competicion', COUNT(*)
FROM SILVER.FACT_JUGADOR_PARTIDO f
WHERE NOT EXISTS (SELECT 1 FROM SILVER.DIM_COMPETICION d WHERE d.id_competicion = f.id_competicion);

-- Filas donde el club del jugador no es ni el local ni el visitante
SELECT COUNT(*) AS club_no_coincide
FROM SILVER.FACT_JUGADOR_PARTIDO
WHERE id_club NOT IN (id_club_local, id_club_visitante);

-- Resultados
SELECT resultado, COUNT(*) AS n
FROM SILVER.FACT_JUGADOR_PARTIDO
GROUP BY resultado
ORDER BY resultado;

-- Distribución de la nota
SELECT
  COUNT(*)                         AS filas,
  ROUND(AVG(nota_partido), 2)      AS media,
  MIN(nota_partido)                AS minimo,
  MAX(nota_partido)                AS maximo,
  COUNT_IF(nota_partido = 10)      AS en_10,
  COUNT_IF(nota_partido = 1)       AS en_1
FROM SILVER.FACT_JUGADOR_PARTIDO;

-- Temporadas, para compararlas con DIM_TEMPORADA
SELECT id_temporada, COUNT(*) AS filas
FROM SILVER.FACT_JUGADOR_PARTIDO
GROUP BY id_temporada
ORDER BY id_temporada;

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
  MAX(nombre) AS nombre,
  COUNT(*)    AS partidos
FROM equipos e
WHERE NOT EXISTS (SELECT 1 FROM SILVER.DIM_CLUB d WHERE d.id_club = e.id_club)  -- club_id: clave de DIM_CLUB
GROUP BY id_club
ORDER BY partidos DESC;


SELECT tipo_equipo, COUNT(*) AS n
FROM SILVER.DIM_CLUB
GROUP BY tipo_equipo;







