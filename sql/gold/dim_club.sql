-- Ajustes en dim club antes de crear relaciones: hay registros en fact que no tienen relacion con club (p.ej. las selecciones internacionales)

ALTER TABLE SILVER.DIM_CLUB ADD COLUMN tipo_equipo VARCHAR;
UPDATE SILVER.DIM_CLUB SET tipo_equipo = 'Club';

INSERT INTO SILVER.DIM_CLUB (id_club, nombre, tipo_equipo)
WITH usados AS (
    SELECT TRY_TO_NUMBER(f.ID_CLUB) AS id_club,
           MAX(IFF(c.es_seleccion, 1, 0)) AS es_seleccion
    FROM SILVER.FACT_JUGADOR_TEMPORADA f
    JOIN SILVER.DIM_COMPETICION c ON f.ID_COMPETICION = c.id_competicion
    GROUP BY 1
),
nombres AS (
    SELECT TRY_TO_NUMBER(home_club_id) AS id_club, home_club_name AS nombre FROM RAW.GAMES
    UNION ALL SELECT TRY_TO_NUMBER(away_club_id), away_club_name FROM RAW.GAMES
    UNION ALL SELECT TRY_TO_NUMBER(from_club_id), from_club_name FROM RAW.TRANSFERS
    UNION ALL SELECT TRY_TO_NUMBER(to_club_id),   to_club_name   FROM RAW.TRANSFERS
)
SELECT u.id_club,
       COALESCE(MAX(n.nombre), 'Equipo ' || u.id_club),
       IFF(u.es_seleccion = 1, 'Selección', 'Club')
FROM usados u
LEFT JOIN nombres n ON n.id_club = u.id_club AND n.nombre IS NOT NULL
WHERE u.id_club IS NOT NULL
  AND u.id_club NOT IN (SELECT id_club FROM SILVER.DIM_CLUB)
GROUP BY u.id_club, u.es_seleccion;

