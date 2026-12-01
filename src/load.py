import pandas as pd
import snowflake.connector
import os
from dotenv import load_dotenv
from src.utils.config import get_base_dir, get_data_dir
from pathlib import Path
import csv
import gzip
import shutil
import time


CHUNK_ROWS = 250_000      # filas por trozo
BIG_FILE_MB = 100         # por encima de este tamaño se trocea
PUT_RETRIES = 3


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


#----------------------------------------------------------------------------------
# Función que divide la subida de un CSV grande en trozos, cada uno con su cabecera
#----------------------------------------------------------------------------------


def split_csv(path, chunk_rows=CHUNK_ROWS):
    """Divide un CSV grande en trozos .csv.gz, cada uno con su cabecera."""
    out_dir = path.parent / "_chunks" / path.stem
    shutil.rmtree(out_dir, ignore_errors=True)
    out_dir.mkdir(parents=True)

    with open(path, encoding="utf-8", newline="") as f:
        reader = csv.reader(f)
        header = next(reader)
        out, writer, part, n = None, None, 0, 0
        for row in reader:
            if out is None or n >= chunk_rows:
                if out:
                    out.close()
                out = gzip.open(out_dir / f"{path.stem}_{part:03d}.csv.gz",
                                "wt", encoding="utf-8", newline="")
                writer = csv.writer(out)
                writer.writerow(header)
                part, n = part + 1, 0
            writer.writerow(row)
            n += 1
        if out:
            out.close()
    return out_dir


def put_with_retry(cur, sql, retries=PUT_RETRIES):
    """Reintenta el PUT si la red se corta a mitad de subida."""
    for attempt in range(1, retries + 1):
        try:
            cur.execute(sql)
            return
        except snowflake.connector.errors.Error as e:
            print(f"PUT fallido (intento {attempt}/{retries}): {e}")
            if attempt == retries:
                raise
            time.sleep(10)


#----------------------------------------------------------------
# Función que sube un csv a Snowflake y lo carga en una tabla RAW
#----------------------------------------------------------------


def load_data(conn, file_path):

    path = Path(file_path).resolve()
    name = path.stem
    table = f"RAW.{name.upper()}"

    with open(path, encoding="utf-8", newline="") as f:
        cols = [c.strip().upper() for c in next(csv.reader(f))]

    chunks_dir = None
    with conn.cursor() as cur:

        # 1) Tabla destino
        col_defs = ", ".join(f"{c} VARCHAR" for c in cols)
        cur.execute(f"CREATE OR REPLACE TABLE {table} ({col_defs})")

        # 2) PUT: fichero único si es pequeño, trozos si es grande
        cur.execute(f"REMOVE @RAW.STG_FOOTBALL/{name}/")

        size_mb = path.stat().st_size / 1_048_576
        if size_mb > BIG_FILE_MB:
            print(f"{path.name} pesa {size_mb:.0f} MB: se divide en trozos")
            chunks_dir = split_csv(path)
            source, compress = f"{chunks_dir.as_posix()}/*.csv.gz", "FALSE"
        else:
            source, compress = path.as_posix(), "TRUE"

        put_with_retry(cur,
            f"PUT 'file://{source}' @RAW.STG_FOOTBALL/{name}/ "
            f"PARALLEL=1 AUTO_COMPRESS={compress} OVERWRITE=TRUE"
        )

        # 3) Un único COPY INTO (lee todos los ficheros de la subcarpeta)
        cur.execute(f"""
            COPY INTO {table} ({", ".join(cols)})
            FROM @RAW.STG_FOOTBALL/{name}/
            FILE_FORMAT = (FORMAT_NAME = 'RAW.FF_CSV')
            ON_ERROR = ABORT_STATEMENT
            FORCE = TRUE
        """)
        print(cur.fetchall())

        rows = cur.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0]

    if chunks_dir:
        shutil.rmtree(chunks_dir, ignore_errors=True)   # borra los trozos locales

    print(f"{table}: {rows:,} filas cargadas")
    return rows


def load_files(only=None):

    data_dir = get_data_dir()
    archivos = sorted(data_dir.glob("*.csv"), key=lambda p: p.stat().st_size)
    if only:
        archivos = [a for a in archivos if a.stem in only]

    conn = None
    fallidos = []
    try:
        conn = connect()
        if conn is None:
            return

        for archivo in archivos:
            print(f"Cargando {archivo.name}...")
            try:
                load_data(conn, archivo)
            except Exception as e:
                print(f"ERROR en {archivo.name}: {e}")
                fallidos.append(archivo.name)
    finally:
        if conn:
            conn.close()
            print("Conexión cerrada")

    print("Ficheros fallidos:", fallidos or "ninguno")

    