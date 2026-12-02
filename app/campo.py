from flask import Blueprint, current_app, render_template, request
from mysql.connector import Error as MySQLError

from db import DatabaseConfigurationError, get_connection

bp_campo = Blueprint("campo", __name__)
MAX_CODIGO_LOTE = 40
MAX_CODIGO_PARCELA = 60
LIMITE_COINCIDENCIAS = 50
ESTADO_HABILITADO = "HABILITADO_PARA_COSECHA"

CONSULTA_LOTE = """
    SELECT l.id_lote, l.codigo_lote, l.especie, l.variedad, l.fecha_siembra,
           l.rendimiento_estimado_tn, l.estado,
           pa.id_parcela, pa.codigo_catastral, pa.sector_agricola,
           pa.codigo_ubigeo,
           pr.nombre_completo AS productor, pr.numero_documento
    FROM lote_agricola l
    JOIN parcela pa ON pa.id_parcela = l.id_parcela
    JOIN productor pr ON pr.id_productor = pa.id_productor
    WHERE l.id_lote = %s AND l.codigo_lote = %s
    LIMIT 1
"""

CONSULTA_LOTES = """
    SELECT l.id_lote, l.codigo_lote, l.especie, l.estado,
           pa.codigo_catastral, pr.nombre_completo AS productor
    FROM lote_agricola l
    JOIN parcela pa ON pa.id_parcela = l.id_parcela
    JOIN productor pr ON pr.id_productor = pa.id_productor
    WHERE l.codigo_lote = %s
"""

CONSULTA_CERTIFICACIONES = """
    SELECT certificacion, codigo_certificacion, entidad_certificadora,
           fecha_inicio, fecha_fin, dias_para_vencer, estado_vigencia
    FROM vw_certificaciones_vigentes_o_vencer
    WHERE id_parcela = %s
    ORDER BY fecha_fin DESC
"""

CONSULTA_INSPECCIONES = """
    SELECT i.numero_acta, i.fecha_inspeccion, i.resultado,
           ins.nombre_completo AS inspector
    FROM inspeccion_pre_cosecha i
    JOIN inspector ins ON ins.id_inspector = i.id_inspector
    WHERE i.id_lote = %s
    ORDER BY i.fecha_inspeccion DESC
    LIMIT 5
"""

CONSULTA_TRATAMIENTOS = """
    SELECT pf.nombre AS producto, t.fecha_aplicacion, t.fecha_liberacion,
           (NOW() < t.fecha_liberacion) AS carencia_activa
    FROM tratamiento_fitosanitario t
    JOIN producto_fitosanitario pf
      ON pf.id_producto_fitosanitario = t.id_producto_fitosanitario
    WHERE t.id_lote = %s
    ORDER BY t.fecha_aplicacion DESC
    LIMIT 5
"""

CONSULTA_HABILITADOS = """
    SELECT id_lote, codigo_lote, codigo_catastral, productor, especie, estado
    FROM vw_lotes_habilitables
    ORDER BY codigo_catastral, id_lote
    LIMIT 20
"""

CONSULTA_HABILITAR = """
    UPDATE lote_agricola
    SET estado = %s
    WHERE id_lote = %s AND codigo_lote = %s AND estado <> %s
"""


def _consulta(cursor, sql, parametros=None):
    cursor.execute(sql, parametros or ())
    return cursor.fetchall()


def _lote_por_id(cursor, id_lote, codigo):
    cursor.execute(CONSULTA_LOTE, (id_lote, codigo))
    return cursor.fetchone()


def _buscar_lotes(cursor, codigo, parcela):
    sql = CONSULTA_LOTES
    parametros = [codigo]
    if parcela:
        sql += " AND pa.codigo_catastral LIKE %s"
        parametros.append(f"%{parcela}%")
    sql += " ORDER BY pa.codigo_catastral, l.id_lote LIMIT 50"
    cursor.execute(sql, parametros)
    return cursor.fetchall()


def _detalle_lote(cursor, lote):
    return (
        _consulta(cursor, CONSULTA_CERTIFICACIONES, (lote["id_parcela"],)),
        _consulta(cursor, CONSULTA_INSPECCIONES, (lote["id_lote"],)),
        _consulta(cursor, CONSULTA_TRATAMIENTOS, (lote["id_lote"],)),
    )


@bp_campo.get("/campo")
def ver():
    entrada = request.args.get("lote")
    parcela_entrada = request.args.get("parcela")
    id_lote = request.args.get("id_lote", type=int)
    codigo = entrada.strip() if entrada is not None else ""
    parcela = parcela_entrada.strip() if parcela_entrada is not None else ""
    lote, coincidencias = None, []
    certificaciones, inspecciones, tratamientos = [], [], []
    habilitados = []
    error = None
    status = 200

    if entrada is not None and not codigo:
        error = "Ingresa un código de lote."
        status = 400
    elif len(codigo) > MAX_CODIGO_LOTE:
        error = f"El código de lote debe tener hasta {MAX_CODIGO_LOTE} caracteres."
        status = 400
    elif len(parcela) > MAX_CODIGO_PARCELA:
        error = f"El código catastral debe tener hasta {MAX_CODIGO_PARCELA} caracteres."
        status = 400

    if error is None:
        try:
            with get_connection().cursor(dictionary=True) as cursor:
                habilitados = _consulta(cursor, CONSULTA_HABILITADOS)
                if entrada is not None:
                    if id_lote is not None:
                        lote = _lote_por_id(cursor, id_lote, codigo)
                        if lote is None:
                            error = "El lote indicado no existe o no coincide con el código."
                            status = 404
                    else:
                        coincidencias = _buscar_lotes(cursor, codigo, parcela)
                        if len(coincidencias) == 1:
                            lote = _lote_por_id(
                                cursor, coincidencias[0]["id_lote"], codigo
                            )
                        elif not coincidencias:
                            error = "No se encontraron lotes con ese código."
                            status = 404
                    if lote:
                        certificaciones, inspecciones, tratamientos = (
                            _detalle_lote(cursor, lote)
                        )
        except (DatabaseConfigurationError, MySQLError) as exc:
            current_app.logger.error(
                "Consulta de campo fallida (%s, código MySQL: %s).",
                type(exc).__name__,
                getattr(exc, "errno", None),
            )
            error = "No se pudo consultar la base de datos."
            status = 503

    return render_template(
        "campo.html", codigo=codigo, parcela=parcela, id_lote=id_lote,
        lote=lote, coincidencias=coincidencias,
        certificaciones=certificaciones, inspecciones=inspecciones,
        tratamientos=tratamientos, habilitados=habilitados, error=error,
        estado_habilitado=ESTADO_HABILITADO, max_codigo=MAX_CODIGO_LOTE,
        max_parcela=MAX_CODIGO_PARCELA,
        limite_coincidencias=LIMITE_COINCIDENCIAS,
    ), status


@bp_campo.post("/campo/habilitar")
def habilitar():
    codigo = (request.form.get("lote") or "").strip()
    id_lote = request.form.get("id_lote", type=int)
    mensaje, error, status = None, None, 200

    if not codigo or id_lote is None:
        error = "Solicitud de habilitación incompleta."
        status = 400
    else:
        try:
            conexion = get_connection()
            with conexion.cursor() as cursor:
                cursor.execute(
                    CONSULTA_HABILITAR,
                    (ESTADO_HABILITADO, id_lote, codigo, ESTADO_HABILITADO),
                )
                actualizados = cursor.rowcount
            if actualizados:
                conexion.commit()
                mensaje = (
                    "Lote habilitado para cosecha: certificación, inspección y "
                    "carencia verificadas por el trigger."
                )
            else:
                conexion.rollback()
                error = "El lote ya estaba habilitado o no existe."
                status = 409
        except (DatabaseConfigurationError, MySQLError) as exc:
            try:
                get_connection().rollback()
            except (DatabaseConfigurationError, MySQLError):
                pass
            detalle = getattr(exc, "msg", None) or "Error de base de datos."
            current_app.logger.error(
                "Habilitación de lote rechazada (%s, código MySQL: %s): %s",
                type(exc).__name__,
                getattr(exc, "errno", None),
                detalle,
            )
            error = f"El trigger rechazó la habilitación: {detalle}"
            status = 409

    return _render_resultado(id_lote, codigo, mensaje, error, status)


def _render_resultado(id_lote, codigo, mensaje, error, status):
    lote = None
    certificaciones, inspecciones, tratamientos, habilitados = [], [], [], []
    try:
        with get_connection().cursor(dictionary=True) as cursor:
            if id_lote is not None and codigo:
                lote = _lote_por_id(cursor, id_lote, codigo)
                if lote:
                    certificaciones, inspecciones, tratamientos = (
                        _detalle_lote(cursor, lote)
                    )
            habilitados = _consulta(cursor, CONSULTA_HABILITADOS)
    except (DatabaseConfigurationError, MySQLError) as exc:
        current_app.logger.error(
            "Recarga de campo fallida (%s, código MySQL: %s).",
            type(exc).__name__,
            getattr(exc, "errno", None),
        )
        if error is None:
            error = "No se pudo consultar la base de datos."
            status = 503

    return render_template(
        "campo.html", codigo=codigo, id_lote=id_lote, lote=lote,
        coincidencias=[], certificaciones=certificaciones,
        inspecciones=inspecciones, tratamientos=tratamientos,
        habilitados=habilitados, error=error, mensaje=mensaje,
        estado_habilitado=ESTADO_HABILITADO, max_codigo=MAX_CODIGO_LOTE,
        max_parcela=MAX_CODIGO_PARCELA,
        limite_coincidencias=LIMITE_COINCIDENCIAS,
    ), status
