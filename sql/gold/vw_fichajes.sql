CREATE OR REPLACE VIEW GOLD.VW_OPORTUNIDADES_FICHAJE AS
WITH temporada_actual AS (
    SELECT pk_temporada
    FROM GOLD.DIM_TEMPORADA
    WHERE es_ultima = TRUE
),
rendimiento AS (
    SELECT
        f.fk_jugador,
        SUM(f.partidos)     AS partidos_temporada,
        SUM(f.minutos)      AS minutos_temporada,
        SUM(f.goles)        AS goles_temporada,
        SUM(f.asistencias)  AS asistencias_temporada,
        SUM(f.score * f.minutos) / NULLIF(SUM(f.minutos), 0) AS score_medio
    FROM GOLD.FACT_JUGADOR_TEMPORADA f
    JOIN temporada_actual t ON f.fk_temporada = t.pk_temporada
    GROUP BY f.fk_jugador
    HAVING SUM(f.minutos) >= 900
),
base AS (
    SELECT
        j.pk_jugador,
        j.nombre,
        j.posicion,
        j.nacionalidad,
        j.club_actual,
        j.url_foto,
        DATEDIFF('year', j.fecha_nacimiento, CURRENT_DATE()) AS edad,
        j.valor_mercado_actual_eur,
        ROUND(j.valor_mercado_actual_eur / 1000000, 1) AS valor_mercado_millones,
        CASE
            WHEN j.valor_mercado_actual_eur < 2000000  THEN '1. Hasta 2 M'
            WHEN j.valor_mercado_actual_eur < 10000000 THEN '2. De 2 a 10 M'
            WHEN j.valor_mercado_actual_eur < 30000000 THEN '3. De 10 a 30 M'
            ELSE '4. Más de 30 M'
        END AS tramo_valor,
        r.partidos_temporada,
        r.minutos_temporada,
        r.goles_temporada,
        r.asistencias_temporada,
        r.score_medio
    FROM rendimiento r
    JOIN GOLD.DIM_JUGADOR j ON j.pk_jugador = r.fk_jugador
    WHERE j.valor_mercado_actual_eur > 0
)
SELECT
    *,
    ROUND(AVG(score_medio) OVER (PARTITION BY posicion, tramo_valor), 2) AS score_medio_grupo,
    COUNT(*) OVER (PARTITION BY posicion, tramo_valor)                   AS jugadores_en_grupo,
    ROUND(score_medio - AVG(score_medio) OVER (PARTITION BY posicion, tramo_valor), 2) AS dif_score_grupo,
       CASE
        WHEN COUNT(*) OVER (PARTITION BY posicion, tramo_valor) >= 10
        THEN ROUND(100 * PERCENT_RANK() OVER (PARTITION BY posicion, tramo_valor ORDER BY score_medio), 1)
    END AS indice_oportunidad
FROM base;


SELECT nombre, posicion, tramo_valor, score_medio, indice_oportunidad
FROM GOLD.VW_OPORTUNIDADES_FICHAJE
ORDER BY indice_oportunidad DESC
;

