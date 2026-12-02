CREATE OR REPLACE TABLE SILVER.DIM_JUGADOR AS
SELECT
    PLAYER_ID                                       AS id_jugador,
    NULLIF(TRIM(NAME), '')                          AS nombre,
    NULLIF(TRIM(POSITION), '')                      AS posicion,
    NULLIF(TRIM(SUB_POSITION), '')                  AS subposicion,
    NULLIF(TRIM(FOOT), '')                          AS pie,
    NULLIF(TRY_TO_NUMBER(HEIGHT_IN_CM), 0)          AS altura_cm,
    TRY_TO_TIMESTAMP(DATE_OF_BIRTH::STRING)::DATE   AS fecha_nacimiento,
    NULLIF(TRIM(COUNTRY_OF_CITIZENSHIP), '')        AS nacionalidad,
    CURRENT_CLUB_ID                                 AS club_actual_id,
    NULLIF(TRIM(CURRENT_CLUB_NAME), '')             AS club_actual,
    NULLIF(TRY_TO_NUMBER(MARKET_VALUE_IN_EUR), 0)   AS valor_mercado_actual_eur
FROM RAW.PLAYERS
QUALIFY ROW_NUMBER() OVER (PARTITION BY PLAYER_ID ORDER BY LAST_SEASON DESC) = 1;