from datetime import datetime
from decimal import Decimal, InvalidOperation

from flask import Blueprint, render_template, request, redirect, url_for
from mysql.connector import Error as MySQLError

from db import DatabaseConfigurationError, get_connection

bp_acopio = Blueprint("acopio", __name__)


def consultar(sql, parametros=()):
    with get_connection().cursor(dictionary=True) as cursor:
        cursor.execute(sql, parametros)
        return cursor.fetchall()


def registrar(procedimiento, parametros):
    conexion = get_connection()
    with conexion.cursor() as cursor:
        marcas = ", ".join(["%s"] * len(parametros))
        cursor.execute(f"CALL {procedimiento}({marcas})", parametros)
        while True:
            if cursor.with_rows:
                cursor.fetchall()
            if not cursor.nextset():
                break
    conexion.commit()


@bp_acopio.route("/acopio", methods=["GET", "POST"])
def pantalla():
    error = None
    mensaje = request.args.get("mensaje", "")
    codigo = request.values.get("ticket", "").strip()
    demo = request.values.get("demo") == "1"
    lotes, calibres, destinos, recientes = [], [], [], []
    ticket, ejemplo = None, None

    if request.method == "POST":
        try:
            accion = request.form["accion"]
            if accion == "ticket":
                codigo = request.form["codigo"].strip()
                registrar("sp_registrar_ticket", (
                    codigo, int(request.form["lote"]),
                    request.form["cosecha"],
                    request.form["recepcion"].replace("T", " "),
                    request.form["placa"].strip() or None,
                ))
                mensaje = "Ticket registrado correctamente."
            elif accion == "calidad":
                registrar("sp_registrar_control_calidad", (
                    int(request.form["id_ticket"]),
                    request.form["fecha_control"].replace("T", " "),
                    Decimal(request.form["bruto"]), Decimal(request.form["tara"]),
                    Decimal(request.form["descarte"]), int(request.form["calibre"]),
                    int(request.form["destino"]),
                ))
                mensaje = "Control de calidad registrado correctamente."
            elif accion == "liquidacion":
                registrar("sp_registrar_liquidacion", (
                    int(request.form["id_ticket"]),
                    request.form["fecha_liquidacion"].replace("T", " "),
                ))
                mensaje = "Liquidación registrada correctamente."
            else:
                raise ValueError("Operación desconocida.")
            return redirect(url_for("acopio.pantalla", ticket=codigo,
                                    demo=int(demo), mensaje=mensaje))
        except MySQLError as exc:
            try:
                get_connection().rollback()
            except (MySQLError, DatabaseConfigurationError):
                pass
            error = f"MySQL rechazó la operación: {exc.msg}"
        except DatabaseConfigurationError:
            error = "Revisa la configuración de la conexión a MySQL."
        except (ValueError, InvalidOperation, KeyError):
            error = "Revisa los datos ingresados."

    try:
        lotes = consultar("""SELECT id_lote, codigo_lote, id_parcela, estado
                             FROM lote_agricola ORDER BY id_lote""")
        calibres = consultar("SELECT id_calibre, codigo FROM calibre ORDER BY codigo")
        destinos = consultar("SELECT id_destino_comercial, nombre FROM destino_comercial ORDER BY nombre")
        recientes = consultar("""SELECT codigo_ticket, estado FROM ticket_acopio
                                 ORDER BY id_ticket DESC LIMIT 15""")
        if codigo:
            filas = consultar("""
                SELECT t.id_ticket, t.codigo_ticket, t.estado, t.fecha_recepcion,
                       c.id_control_calidad, c.peso_neto_pagable_kg,
                       l.id_liquidacion, l.precio_kg_aplicado_pen, l.importe_total_pen
                FROM ticket_acopio t
                LEFT JOIN control_calidad c ON c.id_ticket = t.id_ticket
                LEFT JOIN liquidacion l ON l.id_ticket = t.id_ticket
                WHERE t.codigo_ticket = %s
            """, (codigo,))
            ticket = filas[0] if filas else None
        # Reutilizar fechas y categorías de un ticket válido de la carga de prueba.
        if demo:
            filas = consultar("""
                SELECT t.id_lote, t.fecha_cosecha, t.fecha_recepcion,
                       c.fecha_control, c.id_calibre, c.id_destino_comercial,
                       l.fecha_liquidacion
                FROM ticket_acopio t
                JOIN lote_agricola a ON a.id_lote = t.id_lote
                JOIN control_calidad c ON c.id_ticket = t.id_ticket
                JOIN liquidacion l ON l.id_ticket = t.id_ticket
                WHERE a.estado = 'HABILITADO_PARA_COSECHA'
                  AND t.codigo_ticket LIKE 'TK-2026-%'
                ORDER BY t.id_ticket LIMIT 1
            """)
            ejemplo = filas[0] if filas else None
    except (MySQLError, DatabaseConfigurationError):
        error = error or "No se pudo consultar la base de datos."

    ahora = datetime.now()
    return render_template("acopio.html", lotes=lotes, calibres=calibres,
                           destinos=destinos, recientes=recientes, ticket=ticket,
                           codigo=codigo, demo=demo, ejemplo=ejemplo, error=error,
                           mensaje=mensaje, ahora=ahora,
                           codigo_demo=ahora.strftime("DEMO-%Y%m%d-%H%M%S-%f"))
