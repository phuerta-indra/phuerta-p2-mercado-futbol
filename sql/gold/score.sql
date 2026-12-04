ALTER TABLE GOLD.FACT_JUGADOR_TEMPORADA ADD COLUMN IF NOT EXISTS score_10 NUMBER(4,2);

UPDATE GOLD.FACT_JUGADOR_TEMPORADA SET score_10 = NULL;

MERGE INTO GOLD.FACT_JUGADOR_TEMPORADA t
USING (
    WITH base AS (
        SELECT f.fk_jugador, f.fk_temporada, f.fk_club, f.fk_competicion,
               f.minutos,
               CASE j.posicion WHEN 'Attack' THEN 'Attack'           -- ajusta el nombre de la columna
                               WHEN 'Midfield' THEN 'Midfield'
                               ELSE 'Defensa/Portero' END AS grupo_pos,
               (f.goles + 0.7 * f.asistencias) * 90 / f.minutos AS ofensiva,
               (f.amarillas + 3 * f.rojas) * 90 / f.minutos     AS disciplina
        FROM GOLD.FACT_JUGADOR_TEMPORADA f
        JOIN GOLD.DIM_JUGADOR j ON f.fk_jugador = j.pk_jugador
        WHERE f.minutos >= 180                                        -- CAMBIO: antes 450
    ),
    grupos AS (                                                       -- CAMBIO: bloque nuevo
        SELECT *,
               COUNT(*) OVER (PARTITION BY fk_temporada, fk_competicion, grupo_pos) AS n_grupo
        FROM base
    ),
    filtrada AS (                                                     -- CAMBIO: bloque nuevo
        SELECT * FROM grupos WHERE n_grupo >= 10
    ),
    pct AS (
        SELECT *,
          PERCENT_RANK() OVER (PARTITION BY fk_temporada, fk_competicion, grupo_pos ORDER BY ofensiva)        AS p_ofensiva,
          PERCENT_RANK() OVER (PARTITION BY fk_temporada, fk_competicion, grupo_pos ORDER BY minutos)         AS p_participacion,
          PERCENT_RANK() OVER (PARTITION BY fk_temporada, fk_competicion, grupo_pos ORDER BY disciplina DESC) AS p_disciplina
        FROM filtrada                                                 -- CAMBIO: antes leía de base
    ),
    comb AS (
        SELECT *,
          CASE grupo_pos
            WHEN 'Attack'   THEN 0.60 * p_ofensiva + 0.25 * p_participacion + 0.15 * p_disciplina
            WHEN 'Midfield' THEN 0.45 * p_ofensiva + 0.35 * p_participacion + 0.20 * p_disciplina
            ELSE                 0.20 * p_ofensiva + 0.55 * p_participacion + 0.25 * p_disciplina
          END AS nota_bruta
        FROM pct
    )
    SELECT fk_jugador, fk_temporada, fk_club, fk_competicion,
           ROUND(10 * PERCENT_RANK() OVER (
                 PARTITION BY fk_temporada, fk_competicion, grupo_pos ORDER BY nota_bruta), 2) AS score_10
    FROM comb
) s
ON  t.fk_jugador = s.fk_jugador AND t.fk_temporada = s.fk_temporada
AND t.fk_club = s.fk_club       AND t.fk_competicion = s.fk_competicion
WHEN MATCHED THEN UPDATE SET t.score_10 = s.score_10;

SELECT SCORE_10, COUNT(*) FROM GOLD.FACT_JUGADOR_TEMPORADA GROUP BY SCORE_10;

SELECT * FROM GOLD.DIM_JUGADOR LIMIT 10;
