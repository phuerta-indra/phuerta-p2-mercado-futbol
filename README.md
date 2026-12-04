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
      - [Score por jugador](#score-por-jugador)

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

Se construye a partir de [appearances.csv](data/appearances.csv) y se localiza la temporada a través de [games.csv](data/games.csv).
  
> **Granularidad:** jugador x temporada x club x competición

#### Controles de Calidad y Decisiones






### Capa GOLD

#### Claves relacionales

Para que la relación se identifique con el nombre se cambia el nombre de las columnas `id_*` por `pk_*` en las dimensiones y `fk_*` en la tabla de hechos.

Los tipos de datos para las claves son los mismos en ambos lados de la relación, siendo NUMBER para jugador, club y temporada y VARCHAR para competición.

#### Modelo de Estrella



#### Integridad

Para asegurar la integridad de los datos:

  - Unicidad y ausencia de nulos para cada `pk_*`
  - Sin duplicados en el grano de la tabla de hechos
  - Sin huérfanos: todas las `fk_*` tienen una correspondencia en su dimensión
  - El recuento de filas en GOLD coincide con el de SILVER

#### Score por jugador

El score se ha definido siguiendo las valoraciones que hace LaLiga Fantasy. El modelo mantiene la idea pero cambia el cálculo.

Este score mide cuánto destaca un jugador respecto a los jugadores de su grupo (misma temporada, competición y posición). Tiene una escala de 0 a 10, donde 10 es el mejor de su grupo y 0 el peor. Es una posición relativa, es decir, que si un score es 8,5 significa que el jugador supera al 85% de los jugadores del grupo con los que se está comparando.

**Requisitos:**

Para que un jugador reciba un score, debe cumplir unos requisitos mínimos para garantizar la consistencia y limpieza del valor. Así un jugador que entró 10 minutos y marcó 2 goles, no distorsiona las métricas:

  - Mínimo de 180 minutos (2 partidos completos): este umbral es común para todas las competiciones.
  - Grupos de al menos 10 jugadores: para que los percentiles no den saltos bruscos

**Cálculo:**

 - Paso 1: Tres medidas por fila
  ```
  ofensiva      = (goles + 0,7 × asistencias) × 90 / minutos
  disciplina    = (amarillas + 3 × rojas) × 90 / minutos
  participación = minutos
  ```

  - Paso 2: primer percentil, cada medida se pasa a una escala entre 0 y 1

  ```
  percentil(x) = (puesto de x en orden ascendente − 1) / (jugadores del grupo − 1)

  p_ofensiva      = percentil(ofensiva)
  p_participación = percentil(participación)
  p_disciplina    = percentil(disciplina), ordenando de mayor a menor
  ```

  - Paso 3: Equivalencia según la posición

  ```
  nota_bruta = w_ofensiva × p_ofensiva + w_participación × p_participación + w_disciplina × p_disciplina
  ```

  Pesos:

  | Posición | w_ofensiva | w_participación | w_disciplina |
|---|---:|---:|---:|
| Delantero | 0,60 | 0,25 | 0,15 |
| Centrocampista | 0,45 | 0,35 | 0,20 |
| Defensa y portero | 0,20 | 0,55 | 0,25 |

 - Paso 4: escala 0-10

  ```
  score_10 = 10 × percentil(nota_bruta)   dentro del mismo grupo, redondeado a 2 decimales
  ```

  > **Ejemplo:** Un delantero con percentiles de 0,9 en ofensiva, 0,7 en participación y 0,5 en disciplina: 0,6 × 0,9 + 0,25 × 0,7 + 0,15 × 0,5 = 0,79. Si esa nota supera al 85 % de los delanteros de su competición y temporada, su score es 8,5.

**Cómo interpretar el score:**

- Solo es comparable dentro de un mismo grupo (temporada, competición y posición). Un 8,0 de un delantero y un 8,0 de un defensa no significan el mismo nivel.
- No es aditivo. No se suma ni se promedia con una media simple. Al agregar por encima del grano de la tabla de hechos (por ejemplo, un jugador en toda una temporada) se usa una media ponderada por minutos en Power BI.
- Un jugador que cambió de club en la misma competición y temporada tiene dos filas y dos scores, cada uno calculado con sus minutos en ese club.



