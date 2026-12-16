-- Añadimos las fotos a la tabla gold

ALTER TABLE GOLD.DIM_JUGADOR ADD COLUMN url_foto VARCHAR;

UPDATE GOLD.DIM_JUGADOR g
SET url_foto = s.url_foto
FROM SILVER.DIM_JUGADOR s
WHERE g.PK_JUGADOR = s.id_jugador;

SELECT v.DATE AS fecha, v.MARKET_VALUE_IN_EUR AS valor_mercado
FROM RAW.PLAYER_VALUATIONS v
JOIN SILVER.DIM_JUGADOR j ON v.PLAYER_ID = j.ID_JUGADOR
WHERE j.nombre ILIKE '%Cristiano Ronaldo%'
ORDER BY v.DATE DESC
LIMIT 15;


SELECT DISTINCT
    type,
    sub_type
FROM raw.competitions
ORDER BY type, sub_type;
