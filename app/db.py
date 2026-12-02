import os

import mysql.connector
from flask import g


class DatabaseConfigurationError(Exception):
    pass


def get_connection():
    # Reutilizamos la conexión durante la petición
    if "mysql_connection" not in g:
        user = os.getenv("MYSQL_USER")
        password = os.getenv("MYSQL_PASSWORD")
        if not user or not password:
            raise DatabaseConfigurationError("Faltan MYSQL_USER o MYSQL_PASSWORD.")
        try:
            port = int(os.getenv("MYSQL_PORT", "3306"))
        except ValueError as exc:
            raise DatabaseConfigurationError("MYSQL_PORT debe ser un entero.") from exc
        if not 1 <= port <= 65535:
            raise DatabaseConfigurationError("MYSQL_PORT está fuera de rango.")
        g.mysql_connection = mysql.connector.connect(
            host=os.getenv("MYSQL_HOST", "127.0.0.1"),
            port=port,
            database=os.getenv("MYSQL_DATABASE", "agro_trazabilidad"),
            user=user,
            password=password,
            charset="utf8mb4",
            connection_timeout=5,
        )
    return g.mysql_connection


def close_connection(_error=None):
    connection = g.pop("mysql_connection", None)
    if connection is not None:
        connection.close()
