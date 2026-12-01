import pandas as pd
import snowflake.connector
import os
from dotenv import load_dotenv
from src.utils.config import get_base_dir, get_data_dir
from pathlib import Path
import csv


#-------------------------------------------------------------
# Función que conecta con Snowflake
#-------------------------------------------------------------


def connect():

    BASE_DIR = get_base_dir()

    # Parámetros para la conexión con Snowflake

    load_dotenv(BASE_DIR / '.env')

    CONNEXION_PARAMS = {
            'user' : os.environ['SNOWFLAKE_USER'],
            'password' : os.environ['SNOWFLAKE_PASSWORD'],
            'account' : os.environ['SNOWFLAKE_ACCOUNT'],
            'role' : os.environ['SNOWFLAKE_ROLE'],
            'warehouse' : os.environ['SNOWFLAKE_WAREHOUSE'],
            'database' : os.environ['SNOWFLAKE_DATABASE'],
            'schema' : os.environ['SNOWFLAKE_SCHEMA'],
            'enable_server_session_keep_alive_auto_detection': True,
            'paramstyle' : "qmark",
        }

    try:
        conn = snowflake.connector.connect(**CONNEXION_PARAMS)
        print('Se ha conectado a Snowflake')
        return conn

    except snowflake.connector.errors.Error as e:
        print(f'No se puedo conectar a Snowflake: {e}')
        return None


#----------------------------------------------------------------
# Función que sube un csv a Snowflake y lo carga en una tabla RAW
#----------------------------------------------------------------


def load_data(conn, file_path):

    path = Path(file_path).resolve()
    name = path.stem                     # players.csv -> players
    table = f"RAW.{name.upper()}"

    # Solo la cabecera, sin cargar el CSV completo
    with open(path, encoding="utf-8", newline="") as f:
        cols = [c.strip().upper() for c in next(csv.reader(f))]

    with conn.cursor() as cur:

        # 1) Tabla destino (todo VARCHAR; el tipado se hace en SILVER)
        col_defs = ", ".join(f"{c} VARCHAR" for c in cols)
        cur.execute(f"CREATE OR REPLACE TABLE {table} ({col_defs})")

        # 2) PUT a una subcarpeta del stage por tabla
        cur.execute(f"REMOVE @RAW.STG_FOOTBALL/{name}/")
        cur.execute(
            f"PUT 'file://{path.as_posix()}' @RAW.STG_FOOTBALL/{name}/ "
            f"AUTO_COMPRESS=TRUE OVERWRITE=TRUE"
        )

        # 3) Un único COPY INTO con todas las columnas
        cur.execute(f"""
            COPY INTO {table} ({", ".join(cols)})
            FROM @RAW.STG_FOOTBALL/{name}/
            FILE_FORMAT = (FORMAT_NAME = 'RAW.FF_CSV')
            ON_ERROR = ABORT_STATEMENT
            FORCE = TRUE
        """)
        print(cur.fetchall())            # rows_parsed / rows_loaded / errors_seen

        rows = cur.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0]

    print(f"{table}: {rows:,} filas cargadas")
    return rows


def load_files():

    data_dir = get_data_dir()

    archivos = list(data_dir.glob("*.csv"))

    if not archivos:
        print(f"No se encontraron archivos CSV en {data_dir}")
        return

    conn = None

    try:
        conn = connect()
        if conn is None:
            return
        
        for archivo in archivos:
            print(f"Cargando {archivo.name}...")
            load_data(conn, archivo)

    except Exception as e:
        print(f"Error al cargar archivos: {e}")

    finally:
        if conn:
            conn.close()
            print("Conexión cerrada")

    