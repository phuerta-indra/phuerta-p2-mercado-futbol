from pathlib import Path

def get_base_dir():
    """
    Obtiene el directorio raíz del proyecto.
    """
    return Path(__file__).resolve().parents[2]

def get_data_dir():
    """
    Obtiene el directorio de datos del proyecto.
    """
    return get_base_dir() / 'data'