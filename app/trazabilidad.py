from flask import Blueprint, current_app, render_template, request
from mysql.connector import Error as MySQLError

from db import DatabaseConfigurationError, get_connection

bp_trazabilidad = Blueprint("trazabilidad", __name__)
PALLET_DEMO = "001761234500000001"
MAX_CODIGO_PALLET = 80
COLUMNAS = (
    ("codigo_ticket", "Ticket"),
    ("codigo_lote", "Lote"),
    ("codigo_catastral", "Parcela"),
    ("nombre_completo", "Productor"),
    ("cantidad_cajas", "Cajas"),
    ("numero_contenedor", "Contenedor"),
    ("codigo_embarque", "Embarque"),
)
CONSULTA_PALLET = """
    SELECT codigo_ticket, codigo_lote, codigo_catastral, nombre_completo,
           cantidad_cajas, numero_contenedor, codigo_embarque
    FROM vw_trazabilidad_reversa
    WHERE codigo_pallet = %s
    ORDER BY codigo_ticket, codigo_lote, numero_contenedor, codigo_embarque
"""


@bp_trazabilidad.get("/trazabilidad")
def buscar():
    entrada = request.args.get("pallet")
    codigo = entrada.strip() if entrada is not None else ""
    # None indica que todavía no se hizo una búsqueda
    filas, error, status = None, None, 200

    if entrada is not None:
        if not codigo or len(codigo) > MAX_CODIGO_PALLET:
            error = "Ingresa un código de pallet de 1 a 80 caracteres."
            status = 400
        else:
            try:
                with get_connection().cursor(dictionary=True) as cursor:
                    # El código va como parámetro para mantenerlo separado del SQL
                    cursor.execute(CONSULTA_PALLET, (codigo,))
                    filas = cursor.fetchall()
            except (DatabaseConfigurationError, MySQLError) as exc:
                current_app.logger.error(
                    "Consulta de trazabilidad fallida (%s, código MySQL: %s).",
                    type(exc).__name__,
                    getattr(exc, "errno", None),
                )
                error = "No se pudo consultar la base de datos."
                status = 503

    return render_template(
        "trazabilidad.html", codigo=codigo, filas=filas, error=error,
        pallet_demo=PALLET_DEMO, columnas=COLUMNAS, max_codigo=MAX_CODIGO_PALLET,
    ), status
