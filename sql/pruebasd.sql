SELECT
    j.PK_JUGADOR                  AS id_jugador,
    j.NOMBRE                        AS nombre_jugador,
    j.POSICION                    AS posicion,
    COUNT(DISTINCT f.FK_TEMPORADA) AS temporadas_jugadas,
    SUM(f.PARTIDOS)               AS partidos,
    SUM(f.MINUTOS)                AS minutos,
    SUM(f.GOLES)                  AS goles
FROM GOLD.FACT_JUGADOR_TEMPORADA f
JOIN GOLD.DIM_COMPETICION c ON f.FK_COMPETICION = c.PK_COMPETICION
JOIN GOLD.DIM_JUGADOR j     ON f.FK_JUGADOR     = j.PK_JUGADOR
WHERE c.NOMBRE = 'Copa America'   -- cambia por la competición que quieras
GROUP BY j.PK_JUGADOR, j.NOMBRE, j.POSICION
ORDER BY minutos DESC;