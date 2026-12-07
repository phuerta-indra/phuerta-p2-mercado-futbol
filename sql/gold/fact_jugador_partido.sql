CREATE OR REPLACE TABLE GOLD.FACT_JUGADOR_PARTIDO AS
SELECT
    f.id_partido,
    f.fecha,
    j.pk_jugador        AS fk_jugador,
    c.pk_club           AS fk_club,
    cl.pk_club          AS fk_club_local,
    cv.pk_club          AS fk_club_visitante,
    co.pk_competicion   AS fk_competicion,
    t.pk_temporada      AS fk_temporada,
    f.resultado,
    f.minutos_jugados,
    f.goles,
    f.asistencias,
    f.amarillas,
    f.rojas,
    f.nota_partido
FROM SILVER.FACT_JUGADOR_PARTIDO f
INNER JOIN GOLD.DIM_JUGADOR      j  ON f.id_jugador        = j.pk_jugador
INNER JOIN GOLD.DIM_CLUB         c  ON f.id_club           = c.pk_club
INNER JOIN GOLD.DIM_CLUB         cl ON f.id_club_local     = cl.pk_club
INNER JOIN GOLD.DIM_CLUB         cv ON f.id_club_visitante = cv.pk_club
INNER JOIN GOLD.DIM_COMPETICION  co ON f.id_competicion    = co.pk_competicion
INNER JOIN GOLD.DIM_TEMPORADA    t  ON f.id_temporada      = t.pk_temporada;

-- 2. Clave primaria compuesta
ALTER TABLE GOLD.FACT_JUGADOR_PARTIDO
    ADD CONSTRAINT pk_fact_jugador_partido PRIMARY KEY (id_partido, fk_jugador);

-- 3. Relaciones con las dimensiones
ALTER TABLE GOLD.FACT_JUGADOR_PARTIDO
    ADD CONSTRAINT fk_fjp_jugador     FOREIGN KEY (fk_jugador)        REFERENCES GOLD.DIM_JUGADOR     (pk_jugador);
ALTER TABLE GOLD.FACT_JUGADOR_PARTIDO
    ADD CONSTRAINT fk_fjp_club        FOREIGN KEY (fk_club)           REFERENCES GOLD.DIM_CLUB        (pk_club);
ALTER TABLE GOLD.FACT_JUGADOR_PARTIDO
    ADD CONSTRAINT fk_fjp_local       FOREIGN KEY (fk_club_local)     REFERENCES GOLD.DIM_CLUB        (pk_club);
ALTER TABLE GOLD.FACT_JUGADOR_PARTIDO
    ADD CONSTRAINT fk_fjp_visitante   FOREIGN KEY (fk_club_visitante) REFERENCES GOLD.DIM_CLUB        (pk_club);
ALTER TABLE GOLD.FACT_JUGADOR_PARTIDO
    ADD CONSTRAINT fk_fjp_competicion FOREIGN KEY (fk_competicion)    REFERENCES GOLD.DIM_COMPETICION (pk_competicion);
ALTER TABLE GOLD.FACT_JUGADOR_PARTIDO
    ADD CONSTRAINT fk_fjp_temporada   FOREIGN KEY (fk_temporada)      REFERENCES GOLD.DIM_TEMPORADA   (pk_temporada);

-- 4. Validación: mismas filas en silver y en gold (esperado: diferencia 0)
SELECT
    (SELECT COUNT(*) FROM SILVER.FACT_JUGADOR_PARTIDO) AS filas_silver,
    (SELECT COUNT(*) FROM GOLD.FACT_JUGADOR_PARTIDO)   AS filas_gold,
    (SELECT COUNT(*) FROM SILVER.FACT_JUGADOR_PARTIDO)
  - (SELECT COUNT(*) FROM GOLD.FACT_JUGADOR_PARTIDO)   AS diferencia;