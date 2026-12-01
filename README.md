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
