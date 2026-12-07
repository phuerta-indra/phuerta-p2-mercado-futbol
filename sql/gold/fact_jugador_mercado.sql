-- 1. Fact en gold
CREATE OR REPLACE TABLE GOLD.FACT_VALOR_MERCADO AS
SELECT
    j.pk_jugador        AS fk_jugador,
    t.pk_temporada      AS fk_temporada,
    f.valor_mercado_eur,
    f.fecha_valoracion
FROM SILVER.FACT_VALOR_MERCADO f
INNER JOIN GOLD.DIM_JUGADOR   j ON f.id_jugador   = j.pk_jugador
INNER JOIN GOLD.DIM_TEMPORADA t ON f.id_temporada = t.pk_temporada;

-- 2. Clave primaria compuesta
ALTER TABLE GOLD.FACT_VALOR_MERCADO
    ADD CONSTRAINT pk_fact_valor_mercado PRIMARY KEY (fk_jugador, fk_temporada);

-- 3. Relaciones con las dimensiones
ALTER TABLE GOLD.FACT_VALOR_MERCADO
    ADD CONSTRAINT fk_fvm_jugador   FOREIGN KEY (fk_jugador)   REFERENCES GOLD.DIM_JUGADOR   (pk_jugador);
ALTER TABLE GOLD.FACT_VALOR_MERCADO
    ADD CONSTRAINT fk_fvm_temporada FOREIGN KEY (fk_temporada) REFERENCES GOLD.DIM_TEMPORADA (pk_temporada);

-- 4. Validación: mismas filas en silver y en gold (esperado: diferencia 0)
SELECT
    (SELECT COUNT(*) FROM SILVER.FACT_VALOR_MERCADO) AS filas_silver,
    (SELECT COUNT(*) FROM GOLD.FACT_VALOR_MERCADO)   AS filas_gold,
    (SELECT COUNT(*) FROM SILVER.FACT_VALOR_MERCADO)
  - (SELECT COUNT(*) FROM GOLD.FACT_VALOR_MERCADO)   AS diferencia;

-- 5. Comprobar las relaciones declaradas (esperado: 2 filas, jugador y temporada)
SHOW IMPORTED KEYS IN TABLE GOLD.FACT_VALOR_MERCADO;