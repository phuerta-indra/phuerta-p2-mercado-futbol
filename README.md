# Análisis Mercado Fútbol

## Índice
- [Análisis Mercado Fútbol](#análisis-mercado-fútbol)
  - [Índice](#índice)
  - [Introducción](#introducción)
  - [Estructura del proyecto](#estructura-del-proyecto)
  - [Obtención de datos](#obtención-de-datos)
    - [Fuente de datos](#fuente-de-datos)
    - [Carga a Snowflake](#carga-a-snowflake)
  - [Modelado de datos](#modelado-de-datos)
    - [Capa RAW](#capa-raw)
      - [Controles](#controles)
    - [Capa SILVER](#capa-silver)
      - [Dimensiones](#dimensiones)
      - [Hechos](#hechos)
      - [Controles de Calidad y Decisiones](#controles-de-calidad-y-decisiones)
    - [Capa GOLD](#capa-gold)
      - [Claves relacionales](#claves-relacionales)
      - [Modelo de Estrella](#modelo-de-estrella)
      - [Integridad](#integridad)
      - [Controles de calidad y decisiones:](#controles-de-calidad-y-decisiones-1)
      - [Score por jugador](#score-por-jugador)
  - [Dashboard Power BI](#dashboard-power-bi)

## Introducción

Este proyecto desarrolla una pipeline de datos para analizar el mercado de fútbol mundial. El objetivo es modelar correctamente grandes cantidades de datos siguiedo la arquitectura Medallion y el modelado en estrella.

## Estructura del proyecto



## Obtención de datos

### Fuente de datos

Los datos se obtuvieron del siguiente [dataset](https://www.kaggle.com/datasets/davidcariboo/player-scores?resource=download&select=game_lineups.csv). Éste se divide en 12 ficheros csv, en el enlace anterior se pueden descargar y consultar los detalles del dataset.

### [Carga a Snowflake](src/load.py)

La carga de datos en crudo se realiza mediante la ejecución de un script de Python. Los pasos seguidos son los siguientes:

 - Generar una conexión con Snowflake --> `connect()`
 - Cargar los datos a partir de un stage --> `load_data()`

Estos son los dos pasos principales que hace el script. Con las funciones `split_csv()` y `put_with_retry()` se dividen los csv que pesan mucho para cargarlos por partes en una misma tabla. Finalmente la función `load_files()` se encarga de aplicar los pasos anteriores mapeando todos los archivos `.csv` que se encuentran almacenados en la carpeta `data`.

> [!WARNING]
> En este repositorio no se incluye la carpeta `data` con el dataset descargado. Puede descargarlo a través de este [enlace](https://www.kaggle.com/datasets/davidcariboo/player-scores?resource=download&select=game_lineups.csv).

## Modelado de datos

Como se adelantaba en la introducción al proyecto, se sigue una arquitectura Medallion dividida en tres capas (RAW, SILVER y GOLD), donde en cada capa se realizan una serie de transformaciones para conseguir un modelo de estrella.

### Capa RAW

En esta capa se almacenan los datos tal cual llegan del origen (tal y como los sube el script de Python). Para guardar los datos primero se almecenan en un stage para despues copiarlos en tablas.

#### Controles

Para comprobar que los datos se han cargado correctamente, en el fichero [`sql/raw/control.sql`](sql/raw/setup.sql).

Resumidamente, estos controles comparan si hay algun duplicado, valor nulo, el número de filas insertadas por tablas y hace una pequeña exploración de datos (tipos de datos, integridad de referencias...) que será de utilidad en la capa SILVER.

### Capa SILVER

En la capa SILVER se han creado las dimensiones y la tabla de hechos, todavía sin relación. En esta capa se preparan las tablas para después en capa GOLD unirlas a través de las primary y foreign keys.

#### Dimensiones

 - **Dimensión jugador (DIM_JUGADOR):** su origen está integramente en [players.csv](data/players.csv). Columnas:
     - Identificador
     - Nombre
     - Nacionalidad (country of citizenship)
     - Fecha de nacimiento
     - Posición
     - Subposición
     - Pie
     - Altura
     - Valor de mercado actual
     - Club actual
  
 - **Dimensión club (DIM_CLUB):** su origen está en [clubs.csv](data/clubs.csv), pero se añadieron equipos y selecciones que no están (ver [controles de calidad y decisiones](#controles-de-calidad-y-decisiones)). Columnas:
     - Identificador
     - Nombre
     - Estadio
     - Aforo estadio
     - Tipo equipo

 - **Dimensión competición (DIM_COMPETICION):** se añadió una columna (``es_seleccion``) derivada de `competition_type = 'national_team_competition` de [games.csv](data/games.csv). Columnas:
     - Identificador
     - Nombre
     - Tipo
     - Subtipo
     - País
     - Confederación
     - Etiqueta (Diferencia competiciones con el mismo nombre)
     - Es selección
  
 - **Dimensión temporada (DIM_TEMPORADA):** identificador de temporada (año de inicio). Columnas
     - Identificador
     - Nombre
     - Año de inicio
     - Década
     - Fecha de inicio
     - Fecha de fin
     - Es última 

#### Hechos

 - **Fact jugador temporada:**

    En la tabla de hechos está compuesto por las siguientes columnas:

    - Identificador Jugador
    - Identificador Temporada
    - Identificador Club
    - Identificador Competición
    - Partidos
    - Minutos
    - Goles
    - Asistencias
    - Amarillas
    - Rojas
    - Score

    Se construye a partir de [appearances.csv](data/appearances.csv) y se localiza la temporada a través de [games.csv](data/games.csv).
      
    > **Granularidad:** jugador x temporada x club x competición

 - **Fact jugador partido:**
    
    - Identificador partido
    - Fecha
    - Identificador jugador
    - Identificador club
    - Identificador club local
    - Identificador club visitante
    - Identificador competición
    - Identificador temporada
    - Resultado
    - Minutos jugados
    - Goles
    - Asistencias
    - Amarillas
    - Rojas 
    - Nota del partido
  
    > **Granularidad:** jugador x partido

 - **Fact valor mercado:**
     - Identificador jugador
     - Identificador temporada
     - Fecha de valoración
     - Valor de mercado en euros

    > **Granularidad:** jugador x temporada


#### Controles de Calidad y Decisiones

- **Solo tablas finales en silver:** dimensiones y hechos. No se conservan tablas
  intermedias (por ejemplo, de apariciones).
- **Jugador sin ficha (id 380365):** aparece en 2 apariciones, pero no existe en
  `PLAYERS`. En vez de descartarlo, se añade su ficha a `DIM_JUGADOR`, para no perder
  esas filas y mantener la integridad referencial. [confirmar cómo se rellenó la ficha]
- **Clubes sin ficha:** había cientos de `club_id` en los hechos sin registro en
  `CLUBS` (clubes menores de copas y selecciones). Se completó `DIM_CLUB` con esos
  equipos, obteniéndolos de los propios datos de partidos (`RAW.GAMES`).
- **Club o selección:** `DIM_CLUB` incluye la columna `tipo_equipo` con los valores
  `'Club'` y `'Selección'`, para distinguir selecciones nacionales (p. ej. las de
  competiciones como FIWC o AFCN) de clubes.
- **Competiciones sin ficha:** se añadieron manualmente a `DIM_COMPETICION` las
  4 competiciones huérfanas (POCP, CGB, KLUB, UKRS).
- **Selecciones en competiciones:** se añadió `es_seleccion` a `DIM_COMPETICION`
  para identificar las competiciones de selecciones.
- **Dimensión de jugador:** se usa la nacionalidad (`country_of_citizenship`) en
  lugar del país de nacimiento.
- **Dimensión de club:** se elimina la competición doméstica; el club se relaciona
  con la competición a través de los hechos.
- **Anomalías detectadas:** 13 jugadores con altura entre 17 y 19 cm, y 25 temporadas
  en la dimensión frente a 12 en el hecho. [confirmar si se corrigen o se dejan como están]


### Capa GOLD

#### Claves relacionales

Para que la relación se identifique con el nombre se cambia el nombre de las columnas `id_*` por `pk_*` en las dimensiones y `fk_*` en la tabla de hechos.

Los tipos de datos para las claves son los mismos en ambos lados de la relación, siendo NUMBER para jugador, club y temporada y VARCHAR para competición.

#### Modelo de Estrella

En esta ocasión, se hicieron varias tablas de hechos construyendo así una constelación de 3 modelos de estrella:

![Modelo Estrella](img/estrella.png)

#### Integridad

Para asegurar la integridad de los datos:

  - Unicidad y ausencia de nulos para cada `pk_*`
  - Sin duplicados en el grano de la tabla de hechos
  - Sin huérfanos: todas las `fk_*` tienen una correspondencia en su dimensión
  - El recuento de filas en GOLD coincide con el de SILVER

#### Controles de calidad y decisiones: 
- Las claves de las dimensiones se renombran como `pk_*` y las de las facts como `fk_*`.
- Las facts se construyen con `INNER JOIN` a todas las dimensiones, y se comprueba
  que gold tiene las mismas filas que silver.
- `DIM_CLUB` se relaciona tres veces con `FACT_JUGADOR_PARTIDO`: club del jugador,
  club local y club visitante.

#### Score por jugador

El score se ha calculado por jugador en su actuación individual en cada partido disputado. Este cálculo tiene en cuenta los datos más relevantes que proporcionan los datasets como goles, asistencias, minutos jugados o tarjetas.

El calculo es sencillo:

 1) Todos los jugadores parten de un 6 (representando un rendimiento normal)
 2) Suma por aportación en ataque:
    - +0,5 por gol
    - +0,35 por asistencia
3) Resta por indisciplina:
    - -0,5 por cada tarjeta amarilla
    - -2 por cada tarjeta roja/expulsión (incluyendo la doble amarilla que no se registra en el dataset como roja)
  
4) Pocos minutos: si el jugador suma menos de 45 minutos, lo que suma por goles y asistencias se reduce a la mitad.
5) Límites: el valor del score se mantiene entre 0 y 10 redondeando a dos decimales.

De esta forma todos los jugadores tienen una nota sin importar los minutos que jueguen. Además, es difícil llegar a una nota alta habiendo jugado pocos minutos, evitando así notas extremas.

Limitaciones:
  - Pocas estadísticas por partido (faltan tiros, a puerta, pases...)
  - Esto hace que los porteros y defensas tengas generalmente notas bajas

### Vista Oportunidad de Fichaje

Vista que alimenta la última hoja del informe de Power BI (**Oportunidades de fichaje**). Responde a una pregunta: **¿qué jugadores rinden más de lo que cuestan?**

Devuelve **una fila por jugador** con su rendimiento en la última temporada, su valor de mercado actual y un **índice de oportunidad de 0 a 100**. El índice compara a cada jugador solo con los de su misma posición y su mismo tramo de valor.

La lógica se construye en tres pasos (una CTE por paso):

1. **`temporada_actual`**: localiza la última temporada en `DIM_TEMPORADA` mediante el indicador `es_ultima`.
2. **`rendimiento`**: agrega `FACT_JUGADOR_TEMPORADA` por jugador para esa temporada. Un jugador puede tener varias filas (varios clubes o competiciones), así que suma partidos, minutos, goles y asistencias, y calcula el **score medio ponderado por minutos**. Solo se conservan jugadores con **al menos 900 minutos** (unos 10 partidos completos) para que el score sea representativo.
3. **`base`**: une con `DIM_JUGADOR` para añadir los datos descriptivos, calcula la edad y asigna el **tramo de valor** a partir del valor de mercado actual. Se descartan jugadores sin valor de mercado.

El `SELECT` final aplica funciones de ventana sobre cada grupo (posición + tramo de valor) para calcular:

- `score_medio_grupo`: media del score de los jugadores del grupo.
- `jugadores_en_grupo`: tamaño del grupo.
- `dif_score_grupo`: puntos de score por encima (o por debajo) de la media de su grupo.
- `indice_oportunidad`: **percentil del score dentro del grupo**, de 0 a 100. Un 95 significa que el jugador rinde más que el 95 % de los de su misma posición y tramo de precio. Si el grupo tiene menos de 10 jugadores queda a `NULL`, porque con tan pocos el percentil no es fiable.

### Tramos de valor

| Tramo | Valor de mercado |
|---|---|
| 1. Hasta 2 M | menos de 2 M€ |
| 2. De 2 a 10 M | de 2 a 10 M€ |
| 3. De 10 a 30 M | de 10 a 30 M€ |
| 4. Más de 30 M | 30 M€ o más |

Los umbrales están en un único `CASE` de la CTE `base`, por lo que se pueden ajustar fácilmente.

### Columnas principales

| Columna | Descripción |
|---|---|
| `pk_jugador`, `nombre`, `posicion`, `nacionalidad`, `club_actual`, `url_foto` | Datos del jugador (`DIM_JUGADOR`) |
| `edad` | Años cumplidos a la fecha de ejecución |
| `valor_mercado_eur`, `valor_mercado_millones` | Valor de mercado actual |
| `tramo_valor` | Tramo de precio (ver tabla anterior) |
| `partidos_temporada`, `minutos_temporada`, `goles_temporada`, `asistencias_temporada` | Totales de la última temporada |
| `score_medio` | Score medio ponderado por minutos (0-10) |
| `score_medio_grupo`, `jugadores_en_grupo`, `dif_score_grupo` | Referencia del grupo de comparación |
| `indice_oportunidad` | Percentil dentro del grupo (0-100) |

## Dashboard Power BI

El dashboard está estructurado en 5 hojas: un resumen ejecutivo, una hoja de mercado para analizar clubes y ligas, información sobre un club en concreto, ficha de un jugador en concreto y una hoja de oportunidades de fichaje.

![Resumen Ejecutivo](img/1.png)

![Mercado: club y liga](img/2.png)

![Información club](img/3.png)

![Ficha jugador](img/4.png)

![Oportunidad Fichaje](img/5.png)



 