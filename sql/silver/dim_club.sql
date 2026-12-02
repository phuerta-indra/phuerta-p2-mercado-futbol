-- Creamos la dimensión para los clubs con su competición, nombre, estadio y 

CREATE OR REPLACE TABLE SILVER.DIM_CLUB AS
SELECT
    CLUB_ID                                   AS id_club,
    NULLIF(TRIM(NAME), '')                    AS nombre,
    NULLIF(TRIM(STADIUM_NAME), '')            AS estadio,
    NULLIF(TRY_TO_NUMBER(STADIUM_SEATS), 0)   AS aforo_estadio
FROM RAW.CLUBS
QUALIFY ROW_NUMBER() OVER (PARTITION BY CLUB_ID ORDER BY LAST_SEASON DESC) = 1;

