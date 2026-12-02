# Inventario de objetos de la base de datos

**Proyecto:** Sistema de Trazabilidad Agroexportadora
**Curso:** Base de Datos I - UNMSM 2026-2
**Responsable:** Pacara
**Destinatario:** Matias (informe tecnico)
**Base:** `agro_trazabilidad` (MySQL 8.0.16+, InnoDB, utf8mb4)
**Fuente:** `scripts/01_esquema.sql`, `scripts/04_objetos_campo_fitosanitario.sql`, `scripts/05_objetos_acopio_embarque.sql`, `scripts/06_carga_campo.sql`

Resumen: **24 tablas**, **4 vistas**, **3 funciones**, **26 procedimientos persistentes**, **12 triggers**. Los procedimientos de prueba (`sp_pruebas_*`) y el de carga (`sp_carga_campo_castro`) son temporales: se eliminan al terminar su script.

---

## 1. Tablas

| # | Tabla | Finalidad | Llave primaria | Script |
|---|---|---|---|---|
| 1 | `tipo_asociacion` | Catalogo del tipo de productor (cooperativa, independiente, proveedor) | `id_tipo_asociacion` | 01 |
| 2 | `entidad_financiera` | Bancos usados para pagar al productor | `id_entidad_financiera` | 01 |
| 3 | `ubigeo` | Division politica del Peru (codigo INEI de 6 digitos) | `codigo_ubigeo` | 01 |
| 4 | `producto_fitosanitario` | Plaguicidas con periodo de carencia y registro SENASA | `id_producto_fitosanitario` | 01 |
| 5 | `naviera` | Lineas navieras de exportacion | `id_naviera` | 01 |
| 6 | `puerto` | Puertos de salida y destino (pais ISO 3166-1) | `id_puerto` | 01 |
| 7 | `calibre` | Calibres comerciales de la fruta | `id_calibre` | 01 |
| 8 | `destino_comercial` | Mercados o destinos comerciales | `id_destino_comercial` | 01 |
| 9 | `productor` | Productor/cooperativa con tipo de asociacion y datos de pago | `id_productor` | 01 |
| 10 | `parcela` | Parcela georreferenciada del productor (poligono SRID 4326) | `id_parcela` | 01 |
| 11 | `lote_agricola` | Lote de cultivo dentro de una parcela | `id_lote` | 01 |
| 12 | `certificacion` | Certificaciones vigentes por parcela | `id_certificacion` | 01 |
| 13 | `inspector` | Inspectores autorizados para actas pre-cosecha | `id_inspector` | 01 |
| 14 | `tratamiento_fitosanitario` | Aplicaciones de plaguicida; `fecha_liberacion` es columna generada | `id_tratamiento` | 01 |
| 15 | `inspeccion_pre_cosecha` | Actas de inspeccion con resultado y observaciones | `id_inspeccion` | 01 |
| 16 | `ticket_acopio` | Recepcion de cosecha por lote | `id_ticket` | 01 |
| 17 | `control_calidad` | Pesaje y clasificacion; `peso_neto_pagable_kg` es columna generada | `id_control_calidad` | 01 |
| 18 | `tarifa` | Precio por kg segun calibre y destino, con vigencia | `id_tarifa` | 01 |
| 19 | `liquidacion` | Pago al productor; `importe_total_pen` es columna generada | `id_liquidacion` | 01 |
| 20 | `embarque_maritimo` | Embarque con naviera, puertos, temperaturas y zarpe | `id_embarque` | 01 |
| 21 | `contenedor_maritimo` | Contenedor fisico; se despacha en 0..1 embarque | `id_contenedor` | 01 |
| 22 | `pallet` | Pallet fisico; `cantidad_cajas` la mantienen triggers | `id_pallet` | 01 |
| 23 | `ticket_pallet` | N:M entre ticket de acopio y pallet | `(id_ticket, id_pallet)` | 01 |
| 24 | `consolidacion` | N:M entre pallet y contenedor | `id_consolidacion` | 01 |

---

## 2. Indices y restricciones

Convenciones: `uq_` unico, `ck_` check, `fk_` llave foranea, `idx_` indice. Las PK no llevan nombre en MySQL.

| Tabla | Restricciones e indices |
|---|---|
| `tipo_asociacion` | `uq_tipo_asociacion_nombre(nombre)` |
| `entidad_financiera` | `uq_entidad_financiera_nombre(nombre)` |
| `ubigeo` | `ck_ubigeo_formato(codigo_ubigeo REGEXP '^[0-9]{6}$')` |
| `producto_fitosanitario` | `uq_producto_fitosanitario_nombre(nombre)`, `uq_producto_fitosanitario_registro(registro_senasa)` |
| `naviera` | `uq_naviera_nombre(nombre)` |
| `puerto` | `uq_puerto_nombre_pais(nombre, pais)` |
| `calibre` | `uq_calibre_codigo(codigo)` |
| `destino_comercial` | `uq_destino_comercial_nombre(nombre)` |
| `productor` | `uq_productor_documento(tipo_documento, numero_documento)`, `idx_productor_tipo_asociacion`, `idx_productor_entidad_financiera`, `fk_productor_tipo_asociacion`, `fk_productor_entidad_financiera`, `ck_productor_activo` |
| `parcela` | `uq_parcela_codigo_catastral`, `idx_parcela_productor`, `idx_parcela_ubigeo`, `idx_parcela_poligono` (SPATIAL), `fk_parcela_productor`, `fk_parcela_ubigeo` |
| `lote_agricola` | `uq_lote_agricola_parcela_codigo(id_parcela, codigo_lote)`, `fk_lote_agricola_parcela`, `ck_lote_agricola_rendimiento` |
| `certificacion` | `uq_certificacion_codigo`, `idx_certificacion_parcela`, `fk_certificacion_parcela`, `ck_certificacion_fechas` |
| `inspector` | `uq_inspector_documento`, `ck_inspector_autorizado` |
| `tratamiento_fitosanitario` | `idx_tratamiento_lote_fecha(id_lote, fecha_aplicacion)`, `idx_tratamiento_producto`, `fk_tratamiento_lote`, `fk_tratamiento_producto` |
| `inspeccion_pre_cosecha` | `uq_inspeccion_numero_acta`, `idx_inspeccion_lote_fecha`, `idx_inspeccion_inspector`, `fk_inspeccion_lote`, `fk_inspeccion_inspector` |
| `ticket_acopio` | `uq_ticket_acopio_codigo`, `idx_ticket_acopio_lote`, `fk_ticket_acopio_lote`, `ck_ticket_acopio_fechas` |
| `control_calidad` | `uq_control_calidad_ticket`, `idx_control_calidad_calibre`, `idx_control_calidad_destino`, `fk_control_calidad_ticket`, `fk_control_calidad_calibre`, `fk_control_calidad_destino`, `ck_control_calidad_pesos` |
| `tarifa` | `idx_tarifa_calibre_destino`, `fk_tarifa_calibre`, `fk_tarifa_destino`, `ck_tarifa_precio`, `ck_tarifa_vigencia` |
| `liquidacion` | `uq_liquidacion_ticket`, `idx_liquidacion_tarifa`, `fk_liquidacion_ticket`, `fk_liquidacion_tarifa`, `ck_liquidacion_peso`, `ck_liquidacion_precio` |
| `embarque_maritimo` | `uq_embarque_codigo`, `idx_embarque_naviera`, `idx_embarque_puerto_salida`, `idx_embarque_puerto_destino`, `fk_embarque_naviera`, `fk_embarque_puerto_salida`, `fk_embarque_puerto_destino`, `ck_embarque_puertos`, `ck_embarque_temperatura` |
| `contenedor_maritimo` | `uq_contenedor_numero`, `idx_contenedor_embarque`, `fk_contenedor_embarque` |
| `pallet` | `uq_pallet_codigo` |
| `ticket_pallet` | `idx_ticket_pallet_pallet`, `fk_ticket_pallet_ticket`, `fk_ticket_pallet_pallet`, `ck_ticket_pallet_cajas`, `ck_ticket_pallet_peso` |
| `consolidacion` | `uq_consolidacion_pallet_contenedor(id_pallet, id_contenedor)`, `idx_consolidacion_contenedor`, `fk_consolidacion_pallet`, `fk_consolidacion_contenedor` |

---

## 3. Vistas

| Vista | Finalidad | Script |
|---|---|---|
| `vw_certificaciones_vigentes_o_vencer` | Certificaciones por parcela con dias para vencer y estado (VIGENTE/POR_VENCER/VENCIDA) | 04 |
| `vw_lotes_habilitables` | Lotes en estado `HABILITADO_PARA_COSECHA` con parcela y productor | 04 |
| `vw_trazabilidad_reversa` | Desde un pallet: tickets, lotes, parcelas, productores, contenedor y embarque | 05 |
| `vw_liquidacion_productor` | Liquidaciones agrupadas por productor (tickets, kg e importe) | 05 |

---

## 4. Funciones

| Funcion | Finalidad | Script |
|---|---|---|
| `fn_calcular_fecha_liberacion(fecha, id_producto)` | Suma el periodo de carencia a la fecha de aplicacion | 04 |
| `fn_peso_neto(bruto, tara, descarte)` | Calcula el peso neto y valida pesos invalidos | 05 |
| `fn_tarifa_kg(calibre, destino, fecha)` | Devuelve el precio vigente para calibre/destino | 05 |

---

## 5. Procedimientos almacenados

### Campo y control fitosanitario (04)

| Procedimiento | Finalidad |
|---|---|
| `sp_mantenimiento_productor` | Alta y modificacion de productor |
| `sp_mantenimiento_parcela` | Alta y modificacion de parcela |
| `sp_mantenimiento_lote` | Alta y modificacion de lote agricola |
| `sp_mantenimiento_certificacion` | Alta y modificacion de certificacion |
| `sp_registrar_tratamiento` | Registra aplicacion y copia la carencia vigente |
| `sp_mantenimiento_inspeccion` | Alta y modificacion de acta de inspeccion |
| `sp_mantenimiento_tipo_asociacion` | Alta y modificacion de tipo de asociacion |
| `sp_mantenimiento_entidad_financiera` | Alta y modificacion de entidad financiera |
| `sp_mantenimiento_ubigeo` | Alta y modificacion de ubigeo (PK de 6 digitos) |
| `sp_mantenimiento_producto_fitosanitario` | Alta y modificacion de producto fitosanitario |
| `sp_mantenimiento_inspector` | Alta y modificacion de inspector |

### Acopio, empaque y embarque (05)

| Procedimiento | Finalidad |
|---|---|
| `sp_registrar_ticket` | Registra el ticket de acopio |
| `sp_registrar_control_calidad` | Registra pesaje y clasificacion |
| `sp_registrar_liquidacion` | Registra la liquidacion del ticket |
| `sp_armar_pallet` | Crea un pallet |
| `sp_agregar_ticket_pallet` | Agrega cajas de un ticket a un pallet |
| `sp_consolidar_pallet` | Consolida un pallet en un contenedor |
| `sp_asignar_contenedor_embarque` | Asigna un contenedor a un embarque |
| `sp_despachar_contenedor` | Despacha el contenedor |
| `sp_mantenimiento_calibre` | Alta y modificacion de calibre |
| `sp_mantenimiento_destino_comercial` | Alta y modificacion de destino comercial |
| `sp_mantenimiento_tarifa` | Alta y modificacion de tarifa (valida traslape) |
| `sp_mantenimiento_naviera` | Alta y modificacion de naviera |
| `sp_mantenimiento_puerto` | Alta y modificacion de puerto |
| `sp_mantenimiento_contenedor` | Alta y modificacion de contenedor no despachado |
| `sp_mantenimiento_embarque` | Alta y modificacion de embarque no zarpado |

### Carga de datos (06)

`sp_carga_campo_castro` no es persistente: se crea, se ejecuta y se elimina dentro de `06_carga_campo.sql` (ver seccion 7).

---

## 6. Triggers

| Trigger | Tabla | Momento/evento | Finalidad | Script |
|---|---|---|---|---|
| `trg_valida_habilitacion_lote` | `lote_agricola` | BEFORE UPDATE | Exige certificacion vigente, inspeccion aprobada y carencia cumplida para habilitar | 04 |
| `trg_lote_agricola_bi_habilitacion` | `lote_agricola` | BEFORE INSERT | Un lote nuevo no puede nacer habilitado | 04 |
| `trg_inspeccion_pre_cosecha_bi_inspector` | `inspeccion_pre_cosecha` | BEFORE INSERT | Solo un inspector autorizado emite el acta | 04 |
| `trg_inspeccion_pre_cosecha_bu_inspector` | `inspeccion_pre_cosecha` | BEFORE UPDATE | Valida al cambiar de inspector | 04 |
| `trg_ticket_pallet_ai_cajas` | `ticket_pallet` | AFTER INSERT | Suma cajas al pallet | 05 |
| `trg_ticket_pallet_au_cajas` | `ticket_pallet` | AFTER UPDATE | Recalcula cajas del pallet | 05 |
| `trg_ticket_pallet_ad_cajas` | `ticket_pallet` | AFTER DELETE | Descuenta cajas del pallet | 05 |
| `trg_consolidacion_bi_valida` | `consolidacion` | BEFORE INSERT | Impide cargar un pallet en dos contenedores a la vez | 05 |
| `trg_contenedor_maritimo_bu_despacho` | `contenedor_maritimo` | BEFORE UPDATE | Controla el cambio de estado del contenedor | 05 |
| `trg_ticket_acopio_bi_valida` | `ticket_acopio` | BEFORE INSERT | Valida datos del ticket | 05 |
| `trg_liquidacion_bi_pago` | `liquidacion` | BEFORE INSERT | Valida el pago | 05 |
| `trg_liquidacion_bu_pago` | `liquidacion` | BEFORE UPDATE | Valida cambios de estado del pago | 05 |

---

## 7. Objetos temporales

| Objeto | Script | Nota |
|---|---|---|
| `sp_pruebas_campo` | `pruebas/pruebas_campo.sql` | Se elimina al final del script |
| `sp_pruebas_acopio` | `pruebas/pruebas_acopio.sql` | Se elimina al final del script |
| `sp_pruebas_reglas_planta` | `pruebas/pruebas_reglas_planta.sql` | Se elimina al final del script |
| `sp_pruebas_mantenimiento_acopio` | `pruebas/pruebas_mantenimiento_acopio.sql` | Se elimina al final del script |
| `sp_pruebas_mantenimiento_campo` | `pruebas/pruebas_mantenimiento_campo.sql` | Se elimina al final del script |
| `sp_carga_campo_castro` | `06_carga_campo.sql` | Carga de datos de ejemplo; se crea, ejecuta y elimina en el mismo script |

---

## 8. Como regenerar el inventario

Ejecutar `scripts/consultas/inventario_objetos.sql` sobre una instancia con la base creada. Devuelve tablas, indices, restricciones, vistas, funciones, procedimientos, triggers y un conteo resumen. El detalle de nombres fuera de convencion esta en `docs/revision-nombres.md`.
