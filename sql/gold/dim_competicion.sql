ALTER TABLE SILVER.DIM_COMPETICION ADD COLUMN es_seleccion BOOLEAN;

UPDATE SILVER.DIM_COMPETICION
SET es_seleccion = COALESCE(
    id_competicion IN (
        SELECT DISTINCT competition_id FROM RAW.GAMES
        WHERE competition_type = 'national_team_competition'
    ), FALSE);

SELECT id_competicion, nombre, es_seleccion FROM SILVER.DIM_COMPETICION WHERE es_seleccion;