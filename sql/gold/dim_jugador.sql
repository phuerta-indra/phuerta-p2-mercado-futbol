-- Añadimos las fotos a la tabla gold

ALTER TABLE GOLD.DIM_JUGADOR ADD COLUMN url_foto VARCHAR;

UPDATE GOLD.DIM_JUGADOR g
SET url_foto = s.url_foto
FROM SILVER.DIM_JUGADOR s
WHERE g.PK_JUGADOR = s.id_jugador;