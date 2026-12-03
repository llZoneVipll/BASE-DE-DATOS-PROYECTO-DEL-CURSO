# Sistema de Trazabilidad Agroexportadora, Control de Pequeños Productores y Auditoría de Acopio

**Entrega final** · Curso **Base de Datos I** · UNMSM, Facultad de Ingeniería de Sistemas e Informática
Semestre 2026-2 · Docente: Chávez Soto, Jorge Luis
Consultora: **TrazAndes Consulting S.A.C.** · Grupo 07

Base de datos relacional en MySQL 8 que acredita la trazabilidad de punta a punta, desde la
parcela del pequeño productor hasta el contenedor marítimo, y que hace cumplir dentro del
propio motor las reglas sanitarias y de liquidación que hoy dependen de controles manuales.

---

## 1. Dónde está cada cosa

Esta sección responde qué contiene el paquete y dónde encontrar cada archivo.

| Lo que busca | Carpeta | Contenido |
|---|---|---|
| **Entrega parcial 1** | `docs/entrega-1/` | Perfil del proyecto, gestión del proyecto, la empresa, procesos y reglas de negocio, modelo conceptual. |
| **Entrega parcial 2** | `modelos/logico/` y `scripts/` | Modelo lógico corregido por áreas (`Modelo_Logico_Entrega2.pdf` y sus fuentes) y la base implementada con sus scripts. |
| **Informe Ejecutivo** | `docs/entrega-final/INFORME_EJECUTIVO_FINAL.pdf` | Dirigido a la Gerencia General. Presentación corporativa, objetivos, resumen ejecutivo, costos y beneficios, informe de logros, recomendaciones, actas y participación. |
| **Informe Técnico** | `docs/entrega-final/INFORME_TECNICO_FINAL.pdf` | Dirigido a la gerencia y asesoría en TI. Objetivos técnicos, funcionalidades, alcances y limitaciones, procesos, reglas, los tres modelos de datos, inventario de objetos y esquema implementado. |
| **Documentos de soporte** | `docs/entrega-final/` | Propuesta técnica de infraestructura y DBMS, propuesta económica y políticas de seguridad y respaldo. |
| **Modelo conceptual** | `modelos/conceptual/` | Archivo fuente `.drawio` en notación de Chen extendida. |
| **Modelo lógico** | `modelos/logico/` | Fuentes `.dot`, vectoriales `.svg`, imágenes `.png` y el PDF por áreas de información. |
| **Modelo físico** | `modelos/fisico/` | Fuentes `.dot`, `.svg`, `.png`, el PDF en A3 y el script que lo regenera desde el esquema instalado. Ver `LEEME_MODELO_FISICO.md`. |
| **Procesos de negocio** | `modelos/procesos-bizagi/` | Los cuatro procesos en Bizagi (`.bpm`) con sus exportaciones `.png`. |
| **Scripts de esquema, usuarios, objetos y carga** | `scripts/01` a `scripts/07` | Ver el orden en la sección 3. |
| **Scripts de objetos de programación** | `scripts/04` y `scripts/05` | Procedimientos, funciones, vistas y disparadores. |
| **Scripts de prueba de funcionalidades** | `scripts/08_pruebas.sql` y `scripts/pruebas/` | 97 casos que validan las reglas de negocio. |
| **Exportación de la base de datos** | `respaldo/` | `agro_trazabilidad_dev_d7105bb.sql`, generado con la cuenta técnica de respaldo. |
| **Evidencia de ejecución** | `docs/entrega-final/salida_pruebas.txt` y `docs/entrega-final/evidencia/` | Salida de consola de la instalación con las 97 pruebas, y verificación del respaldo con su SHA-256. |
| **Código fuente de la aplicación** | `app/` | Aplicación Flask con tres pantallas sobre la misma base. |
| **Inventario y dimensionamiento** | `docs/` | `inventario-objetos.md`, `dimensionamiento.md`, `convenciones.md`, `revision-nombres.md`. |

---

## 2. Qué se entrega, en una página

| | |
|---|---|
| Motor | MySQL 8.0 · InnoDB · utf8mb4 |
| Tablas | 24 |
| Llaves foráneas | 26 |
| Índices | 67 |
| Vistas · funciones · procedimientos | 4 · 3 · 26 |
| Disparadores | 12 |
| Roles y usuarios | 6 y 6, bajo mínimo privilegio |
| Pruebas automáticas | **97 aprobadas de 97, 0 fallidas** |
| Datos de demostración | 100 productores · 200 parcelas · 300 lotes · 800 tickets · 140 pallets · 8 contenedores · 4 embarques |
| Instalación completa | Desde cero, con un solo comando, en menos de un minuto |

---

## 3. Cómo instalar y verificar

Requisito: MySQL 8.0 o superior, instancia limpia. Todos los archivos están en UTF-8.

**Paso 1 — Instalar.** Desde la carpeta `scripts/`:

```bash
# CMD o Linux
mysql -u root -p --default-character-set=utf8mb4 --local-infile=1 < ejecutar_todo.sql

# PowerShell
mysql -u root -p --default-character-set=utf8mb4 --local-infile=1 -e "source ejecutar_todo.sql"
```

Ese único comando crea el esquema, los roles y usuarios, los catálogos, todos los objetos de
programación, carga los datos de demostración y ejecuta las 97 pruebas. Las cargas corren con
los disparadores activos, de modo que queda comprobado que las reglas se cumplen sobre datos
reales y no solo sobre casos preparados.

**Paso 2 — Comprobar.** Al final de la salida debe aparecer:

```
pruebas_totales   aprobadas   fallidas
97                97          0
```

Las pruebas identifican sus registros con el prefijo `TST-` y los eliminan al terminar, así que
la base queda exactamente como la dejaron las cargas. La salida de una ejecución real está en
`docs/entrega-final/salida_pruebas.txt`.

**Paso 3 — Levantar la aplicación.** La aplicación usa una cuenta propia de mínimo privilegio,
`agro_app`, que se crea siguiendo las instrucciones de `app/README.md`. Una vez creada,
desde `app/`:

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
Copy-Item .env.example .env        # completar MYSQL_PASSWORD
.\.venv\Scripts\python.exe -m flask --app app:create_app run
```

Abrir <http://127.0.0.1:5000>. Para probar la trazabilidad reversa sirve el código de pallet
`001761234500000001`, generado por la carga de datos.

---

## 4. Restaurar desde el respaldo

El archivo `respaldo/agro_trazabilidad_dev_d7105bb.sql` se generó con la cuenta de mínimo
privilegio `usr_respaldo`, tal como lo prescribe el documento de políticas:

```bash
mysqldump -u usr_respaldo -p --single-transaction --routines --triggers --events \
  --no-tablespaces --hex-blob --default-character-set=utf8mb4 \
  --result-file=agro_trazabilidad_dev_d7105bb.sql agro_trazabilidad
```

No incluye `CREATE DATABASE`, de modo que puede restaurarse en el esquema que se desee sin
sobrescribir una base existente:

```bash
mysql -u root -p -e "CREATE DATABASE restaurada CHARACTER SET utf8mb4;"
mysql -u root -p --default-character-set=utf8mb4 restaurada < respaldo/agro_trazabilidad_dev_d7105bb.sql
mysql -u root -p -e "SELECT COUNT(*) FROM restaurada.parcela;"   -- debe devolver 200
```

La verificación de la restauración y el SHA-256 del archivo están en
`docs/entrega-final/evidencia/Verificacion_Respaldo_d7105bb.txt`.

---

## 5. Correspondencia con el modelo conceptual

| Elemento del diagrama de Chen | Tabla |
|---|---|
| Productor, con generalización disjunta (cooperativa / independiente / proveedor directo) | `productor` + `tipo_asociacion` |
| Parcela · Lote agrícola (entidad débil) | `parcela` · `lote_agricola` |
| Certificación · Tratamiento fitosanitario (fecha de liberación derivada) | `certificacion` · `tratamiento_fitosanitario` |
| Inspección pre-cosecha (número de acta) | `inspeccion_pre_cosecha` |
| Ticket de acopio · Control de calidad | `ticket_acopio` · `control_calidad` (+ `tarifa`, `liquidacion`) |
| Pallet · relación «conforma» (Ticket N:M Pallet) | `pallet` · `ticket_pallet` |
| Consolidación (entidad asociativa Pallet N:M Contenedor) | `consolidacion` |
| Contenedor marítimo · Embarque marítimo (1:N, «se despacha en») | `contenedor_maritimo` (`id_embarque`) · `embarque_maritimo` |

Las convenciones de nomenclatura aplicadas a tablas, columnas, claves, índices y objetos de
programación están en [`docs/convenciones.md`](docs/convenciones.md), y su revisión final en
[`docs/revision-nombres.md`](docs/revision-nombres.md).

---

## 6. Equipo y responsabilidades

| Integrante | Responsabilidad en la entrega final |
|---|---|
| Laurente Matos, José Eduardo | Coordinación, informe ejecutivo, seguridad y catálogos, pruebas e integración |
| Bujaico Bustillos, Jordy Bryan | Objetos de acopio, calidad, liquidación y embarque; propuesta económica |
| Castro Acuña, Jose Manuel | Procesos de negocio, carga de campo, aplicación cliente y propuesta técnica |
| Matias Lomas, Juan Jesus | Esquema físico, modelo lógico, carga de acopio e informe técnico |
| Pacara Ponciano, José Miguel | Objetos de campo y control fitosanitario, inventario de objetos y dimensionamiento |

---

## 7. Flujo de trabajo del repositorio

Rama `main` para lo integrado y verificado; rama `dev` para la integración. Cada integrante
trabajó en su propia rama `apellido/tema` y la unió a `dev` mediante un pull request revisado
por otro compañero. Los cambios al esquema se solicitaron a su responsable. No se subieron
contraseñas reales: las de los scripts son de demostración y deben sustituirse antes de
cualquier uso en producción.