# Aplicación de trazabilidad agroexportadora

Aplicación base en Flask y MySQL 8. Incluye la pantalla de trazabilidad (busca por código de pallet en la vista `vw_trazabilidad_reversa`) y la pantalla de campo (estado del lote, certificaciones y habilitación para cosecha).

## Cargar la base de prueba

Si la instancia está limpia, entra a la carpeta `scripts/` del repositorio y ejecuta:

```powershell
mysql -u root -p --default-character-set=utf8mb4 -e "source ejecutar_todo.sql"
```

Crea una cuenta para esta pantalla como administrador de MySQL. Si ya existe, usa su contraseña y revisa que cuente con el privilegio de consulta sobre la vista.

```sql
CREATE USER 'agro_app'@'localhost' IDENTIFIED BY RANDOM PASSWORD;
GRANT SELECT ON agro_trazabilidad.vw_trazabilidad_reversa TO 'agro_app'@'localhost';
```

## Arrancar en Windows

Usa Python 3.11 o posterior. Desde la carpeta `app/`:

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
Copy-Item .env.example .env
```

En `.env`, completa `MYSQL_PASSWORD` con la contraseña generada por MySQL. Ajusta el host, el puerto o el usuario si usas otra configuración. Mantén `.env` fuera de Git.

```powershell
.\.venv\Scripts\python.exe -m flask --app app:create_app run
```

En Linux o macOS usa `.venv/bin/python` y `cp .env.example .env`. Abre <http://127.0.0.1:5000> y prueba con `001761234500000001`, generado por la carga de acopio y embarque. También puedes buscar un código inexistente para comprobar el aviso sin resultados.

## Integrar campo y acopio

Cada módulo registra su blueprint en `create_app()`, extiende `templates/base.html` para usar la misma navegación y obtiene la conexión con `db.get_connection()`. Flask cierra la conexión cuando termina la petición.

### Probar acopio con la misma cuenta

La cuenta local `agro_app` empieza con acceso a la vista de trazabilidad. Para probar ticket, control de calidad y liquidación desde la aplicación, ejecuta estos permisos como administrador de MySQL después de cargar los scripts:

```sql
GRANT EXECUTE ON PROCEDURE agro_trazabilidad.sp_registrar_ticket TO 'agro_app'@'localhost';
GRANT EXECUTE ON PROCEDURE agro_trazabilidad.sp_registrar_control_calidad TO 'agro_app'@'localhost';
GRANT EXECUTE ON PROCEDURE agro_trazabilidad.sp_registrar_liquidacion TO 'agro_app'@'localhost';

GRANT SELECT ON agro_trazabilidad.lote_agricola TO 'agro_app'@'localhost';
GRANT SELECT ON agro_trazabilidad.calibre TO 'agro_app'@'localhost';
GRANT SELECT ON agro_trazabilidad.destino_comercial TO 'agro_app'@'localhost';
GRANT SELECT ON agro_trazabilidad.ticket_acopio TO 'agro_app'@'localhost';
GRANT SELECT ON agro_trazabilidad.control_calidad TO 'agro_app'@'localhost';
GRANT SELECT ON agro_trazabilidad.liquidacion TO 'agro_app'@'localhost';
```

Ajusta el usuario y el host en esas líneas si configuraste otra cuenta. Las lecturas sirven para los campos del formulario y para mostrar los resultados. Las escrituras se hacen con los procedimientos.

| Paso | Procedimiento | Resultado |
| --- | --- | --- |
| Registrar recepción | `sp_registrar_ticket(codigo, id_lote, fecha_cosecha, fecha_recepcion, placa)` | Devuelve `id_ticket`. Confirma el registro con `commit()` una vez leído el resultado. |
| Registrar calidad | `sp_registrar_control_calidad(id_ticket, fecha, bruto, tara, descarte, id_calibre, id_destino)` | Devuelve `id_control_calidad`. El procedimiento confirma su propia transacción. |
| Liquidar | `sp_registrar_liquidacion(id_ticket, fecha)` | Devuelve `id_liquidacion`. El procedimiento confirma su propia transacción. Consulta `peso_neto_pagable_kg` e `importe_total_pen` en `liquidacion`. |

### Pantalla de campo

`campo.py` registra el blueprint `/campo`. Busca un lote por código y muestra su estado, las certificaciones de la parcela (`vw_certificaciones_vigentes_o_vencer`), las inspecciones pre-cosecha y los tratamientos con su carencia. Como `codigo_lote` solo es único dentro de cada parcela, la búsqueda admite el código catastral opcional y, si hay varias coincidencias, muestra una lista para elegir el lote por parcela. El botón **Habilitar para cosecha** actualiza `lote_agricola.estado`: el trigger `trg_lote_agricola_bu_habilitacion` acepta o rechaza la operación y el mensaje se muestra en la pantalla.

Ejecuta estos permisos como administrador de MySQL después de cargar los scripts:

```sql
GRANT SELECT ON agro_trazabilidad.lote_agricola TO 'agro_app'@'localhost';
GRANT SELECT ON agro_trazabilidad.parcela TO 'agro_app'@'localhost';
GRANT SELECT ON agro_trazabilidad.productor TO 'agro_app'@'localhost';
GRANT SELECT ON agro_trazabilidad.inspeccion_pre_cosecha TO 'agro_app'@'localhost';
GRANT SELECT ON agro_trazabilidad.inspector TO 'agro_app'@'localhost';
GRANT SELECT ON agro_trazabilidad.tratamiento_fitosanitario TO 'agro_app'@'localhost';
GRANT SELECT ON agro_trazabilidad.producto_fitosanitario TO 'agro_app'@'localhost';
GRANT SELECT ON agro_trazabilidad.vw_certificaciones_vigentes_o_vencer TO 'agro_app'@'localhost';
GRANT SELECT ON agro_trazabilidad.vw_lotes_habilitables TO 'agro_app'@'localhost';

GRANT UPDATE (estado) ON agro_trazabilidad.lote_agricola TO 'agro_app'@'localhost';
```

El permiso de escritura se limita a la columna `estado`; los triggers se ejecutan con los privilegios de su definidor.
