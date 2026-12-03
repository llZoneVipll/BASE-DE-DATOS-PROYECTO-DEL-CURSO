# Revision de nombres segun convencion

**Proyecto:** Sistema de Trazabilidad Agroexportadora
**Curso:** Base de Datos I - UNMSM 2026-2
**Responsable:** Pacara
**Referencia:** `docs/convenciones.md`
**Alcance:** `scripts/01_esquema.sql`, `scripts/04_objetos_campo_fitosanitario.sql`, `scripts/05_objetos_acopio_embarque.sql`, `scripts/06_carga_campo.sql`

---

## 1. Resultado general

| Tipo de objeto | Total revisado | Conformes | Observados |
|---|---:|---:|---:|
| Tablas | 24 | 24 | 0 |
| Columnas | 100% de las tablas | Todas | 0 |
| Llaves primarias | 24 | 24 | 0 |
| Llaves foraneas | 26 | 26 | 0 |
| Restricciones `uq_` / `ck_` | 36 | 36 | 0 |
| Indices `idx_` | 21 | 21 | 0 |
| Vistas | 4 | 4 | 0 |
| Funciones | 3 | 3 | 0 |
| Procedimientos persistentes | 26 | 25 | 1 (patron `sp_mantenimiento_`) |
| Triggers | 12 | 11 | 1 |
| Procedimientos temporales | 6 | 5 | 1 |

Las tablas, columnas, llaves, restricciones, indices, vistas y funciones cumplen `snake_case`, singular y los prefijos acordados.

---

## 2. Observaciones

### 2.1 Trigger `trg_valida_habilitacion_lote`

- **Convencion:** `trg_<tabla>_<momento_evento>` (ejemplo: `trg_lote_bu_habilitacion`).
- **Actual:** `trg_valida_habilitacion_lote` describe la accion, no la tabla ni el momento.
- **Esperado:** `trg_lote_agricola_bu_habilitacion`.
- **Origen:** `04_objetos_campo_fitosanitario.sql` (Pacara). Se referencia en `06_carga_campo.sql` (Castro), por lo que el cambio debe coordinarse entre ambos.
- **Accion:** renombrar en 04 y 06 en el mismo commit, o registrar como excepcion aceptada.

### 2.2 Procedimiento `sp_carga_campo_castro`

- **Convencion:** `sp_<verbo>_<objeto>`, sin nombres de personas.
- **Actual:** `sp_carga_campo_castro` incluye el autor.
- **Esperado:** `sp_cargar_campo`.
- **Origen:** `06_carga_campo.sql` (Castro). Es temporal (se elimina al final del script), por lo que no queda en la base.
- **Accion:** renombrar en 06; no afecta otros scripts.

### 2.3 Patron `sp_mantenimiento_<tabla>`

- **Convencion:** `sp_<verbo>_<objeto>`.
- **Actual:** 22 procedimientos usan el sustantivo `mantenimiento` en lugar de un verbo (`registrar`, `actualizar`).
- **Evaluacion:** es un patron uniforme y entendible para CRUD; renombrar los 22 obligaria a tocar todas las pruebas y la aplicacion.
- **Accion:** mantenerlo y documentarlo como convencion interna en `docs/convenciones.md` ("`sp_mantenimiento_<tabla>` para CRUD").

---

## 3. Excepciones aceptadas

| Caso | Motivo |
|---|---|
| PK sin prefijo `pk_` | MySQL no permite nombrar la `PRIMARY KEY`; el nombre `PRIMARY` es fijo. Se documenta la excepcion en `docs/convenciones.md`. |
| `fk_embarque_puerto_salida` y `fk_embarque_puerto_destino` | Dos FK al mismo padre (`puerto`); el sufijo de rol evita colision y es mas claro que `fk_embarque_puerto` repetido. |
| `uq_lote_agricola_parcela_codigo` | La tabla es `lote_agricola`; el nombre respeta `uq_<tabla>_<columnas>`. |

---

## 4. Observacion funcional (no de nombres)

`fn_calcular_fecha_liberacion()` y la columna generada `tratamiento_fitosanitario.fecha_liberacion` calculan lo mismo. No es un problema de nomenclatura, pero conviene definir una sola fuente de verdad: la columna generada es la que persiste; la funcion queda como utilidad para calculos previos a la insercion.

---

## 5. Conclusiones para el informe tecnico

- La convencion se cumple en tablas, columnas, llaves, restricciones, indices, vistas y funciones.
- Quedan dos renombres menores (un trigger y un procedimiento temporal) que dependen de coordinacion con Castro.
- Se recomienda agregar a `docs/convenciones.md` el patron `sp_mantenimiento_<tabla>` y la excepcion de la PK.
