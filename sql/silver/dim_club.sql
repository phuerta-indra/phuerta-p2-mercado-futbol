-- Creamos la dimensión para los clubs con su competición, nombre, estadio y 

CREATE OR REPLACE TABLE SILVER.DIM_CLUB AS
SELECT
    c.CLUB_ID                                   AS id_club,
    NULLIF(TRIM(c.NAME), '')                    AS nombre,
    NULLIF(TRIM(comp.NAME), '')                 AS liga_domestica,
    NULLIF(TRIM(c.STADIUM_NAME), '')            AS estadio,
    NULLIF(TRY_TO_NUMBER(c.STADIUM_SEATS), 0)   AS aforo_estadio
FROM RAW.CLUBS AS c
LEFT JOIN RAW.COMPETITIONS AS comp
       ON c.DOMESTIC_COMPETITION_ID = comp.COMPETITION_ID
QUALIFY ROW_NUMBER() OVER (PARTITION BY c.CLUB_ID ORDER BY c.LAST_SEASON DESC) = 1;

