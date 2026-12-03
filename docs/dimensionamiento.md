# Dimensionamiento de la base de datos

**Proyecto:** Sistema de Trazabilidad Agroexportadora
**Curso:** Base de Datos I - UNMSM 2026-2
**Responsable:** Pacara
**Destinatario:** Castro (propuesta tecnica)
**Base:** `agro_trazabilidad` (MySQL 8.0.16+, InnoDB, utf8mb4)

> Este documento estima filas y tamano por tabla y el crecimiento por campana. Los valores son proyecciones con supuestos explicitos; para medir una instancia real se ejecuta `scripts/consultas/dimensionamiento.sql`.

---

## 1. Supuestos de negocio

| Parametro | Valor asumido | Comentario |
|---|---|---|
| Productores registrados | 5,000 | Cooperativas, independientes y proveedores |
| Parcelas por productor | 2 | Total 10,000 parcelas |
| Lotes por parcela | 2 | Total 20,000 lotes activos |
| Campanas por ano | 2 | Palta Hass: campana principal y secundaria |
| Tickets de acopio por lote y campana | 1 | 20,000 tickets/campana |
| Tratamientos fitosanitarios por lote y campana | 2.5 | 50,000/campana |
| Inspecciones pre-cosecha por lote y campana | 1 | 20,000/campana |
| Pallets por campana | 10,000 | 4 tickets por pallet en promedio |
| Contenedores por ano | 2,000 | 20 pallets por contenedor |
| Embarques por ano | 200 | 10 contenedores por embarque |
| Certificaciones renovadas por ano | 10,000 | Una por parcela |

**Escenario de crecimiento:** 5 anos de operacion con volumen estable.

---

## 2. Filas y tamano por tabla

El tamano de fila es un promedio estimado segun los tipos de dato; el tamano real se valida con `information_schema`. Los catalogos casi no crecen.

| Tabla | Filas iniciales | Filas por ano | Bytes/fila | Datos iniciales (MB) | Datos por ano (MB) |
|---|---:|---:|---:|---:|---:|
| `tipo_asociacion` | 10 | 0 | 50 | 0.000 | 0.000 |
| `entidad_financiera` | 50 | 0 | 140 | 0.007 | 0.000 |
| `ubigeo` | 2,000 | 0 | 250 | 0.477 | 0.000 |
| `producto_fitosanitario` | 300 | 0 | 200 | 0.057 | 0.000 |
| `naviera` | 50 | 0 | 140 | 0.007 | 0.000 |
| `puerto` | 300 | 0 | 150 | 0.043 | 0.000 |
| `calibre` | 100 | 0 | 60 | 0.006 | 0.000 |
| `destino_comercial` | 50 | 0 | 250 | 0.012 | 0.000 |
| `productor` | 5,000 | 500 | 160 | 0.763 | 0.076 |
| `parcela` | 10,000 | 1,000 | 480 | 4.578 | 0.458 |
| `lote_agricola` | 20,000 | 2,000 | 180 | 3.433 | 0.343 |
| `certificacion` | 10,000 | 10,000 | 230 | 2.193 | 2.193 |
| `inspector` | 500 | 50 | 190 | 0.091 | 0.009 |
| `tratamiento_fitosanitario` | 100,000 | 100,000 | 140 | 13.351 | 13.351 |
| `inspeccion_pre_cosecha` | 40,000 | 40,000 | 140 | 5.341 | 5.341 |
| `ticket_acopio` | 40,000 | 40,000 | 160 | 6.104 | 6.104 |
| `control_calidad` | 40,000 | 40,000 | 170 | 6.485 | 6.485 |
| `tarifa` | 2,000 | 2,000 | 60 | 0.114 | 0.114 |
| `liquidacion` | 40,000 | 40,000 | 150 | 5.722 | 5.722 |
| `embarque_maritimo` | 200 | 200 | 220 | 0.042 | 0.042 |
| `contenedor_maritimo` | 2,000 | 2,000 | 70 | 0.134 | 0.134 |
| `pallet` | 20,000 | 20,000 | 120 | 2.289 | 2.289 |
| `ticket_pallet` | 60,000 | 60,000 | 80 | 4.578 | 4.578 |
| `consolidacion` | 22,000 | 22,000 | 60 | 1.259 | 1.259 |

**Totales redondeados**

| Concepto | Inicial | Por ano | A 5 anos |
|---|---:|---:|---:|
| Datos | ~53 MB | ~49 MB | ~298 MB |
| Indices (40% de los datos) | ~21 MB | ~20 MB | ~119 MB |
| **Total** | **~74 MB** | **~69 MB** | **~417 MB** |

Con holgura operativa (undo, binlog, tablas temporales y margen de error del 30%) el almacenamiento recomendado es **1 GB para datos** dentro de un disco de **20 GB** o superior.

---

## 3. Indices y su costo

Los indices son la mayor fuente de sobrecosto de escritura. Se estiman en un **40% del tamano de datos**:

| Grupo de tablas | Indices estimados (MB, a 5 anos) |
|---|---:|
| Tablas transaccionales (`ticket_acopio`, `control_calidad`, `liquidacion`, `tratamiento_fitosanitario`, `inspeccion_pre_cosecha`) | ~65 |
| Empaque (`pallet`, `ticket_pallet`, `consolidacion`, `contenedor_maritimo`, `embarque_maritimo`) | ~25 |
| Maestros (`productor`, `parcela`, `lote_agricola`, `certificacion`, catalogos) | ~29 |
| **Total** | **~119** |

Indices espaciales: `idx_parcela_poligono` es un indice SPATIAL sobre `POLYGON`. Se usa en consultas de ubicacion de parcelas y no crece con los tickets.

---

## 4. Crecimiento por campana

| Objeto | Por campana | Por ano (2 campanas) | Acumulado a 5 anos |
|---|---:|---:|---:|
| `ticket_acopio` | 20,000 | 40,000 | 200,000 |
| `control_calidad` | 20,000 | 40,000 | 200,000 |
| `liquidacion` | 20,000 | 40,000 | 200,000 |
| `tratamiento_fitosanitario` | 50,000 | 100,000 | 500,000 |
| `inspeccion_pre_cosecha` | 20,000 | 40,000 | 200,000 |
| `pallet` | 10,000 | 20,000 | 100,000 |
| `ticket_pallet` | 30,000 | 60,000 | 300,000 |
| `consolidacion` | 11,000 | 22,000 | 110,000 |
| `contenedor_maritimo` | 1,000 | 2,000 | 10,000 |

La campana principal (enero-mayo) concentra ~65% del volumen; la secundaria (agosto-noviembre) ~35%. El pico de escritura coincide con el acopio y el armado de pallets, por lo que la propuesta tecnica debe priorizar rapidez de escritura y respaldo posterior al cierre de campana.

---

## 5. Requerimientos derivados para la propuesta tecnica

| Recurso | Requerimiento minimo | Recomendado | Justificacion |
|---|---|---|---|
| Almacenamiento de datos | 1 GB | 20 GB | 417 MB a 5 anos + holgura |
| Almacenamiento de respaldos | 2x el tamano de datos | 50 GB | Politica de respaldo completo + incremental |
| Memoria RAM | 4 GB | 8-16 GB | `innodb_buffer_pool_size` de 50-70% de la RAM |
| CPU | 2 vCPU | 2-4 vCPU | Pico de escritura en campana |
| Conexiones concurrentes | 20 | 50-100 | 3 pantallas (campo, acopio, trazabilidad) |
| Disponibilidad | 99% | 99.5% | Operacion de acopio no puede detenerse |

**Nota para Castro:** con estos numeros la propuesta tecnica puede comparar MySQL en servidor propio, PostgreSQL y una base administrada en la nube usando el mismo punto de partida de capacidad (1-20 GB de datos, 4-16 GB de RAM).
