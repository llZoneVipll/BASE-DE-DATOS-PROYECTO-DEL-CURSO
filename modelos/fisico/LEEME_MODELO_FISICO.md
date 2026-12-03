# Modelo de Datos Físico

Archivos fuentes del modelo físico del Sistema de Trazabilidad Agroexportadora.
TrazAndes Consulting S.A.C. · Grupo 07 · Base de Datos I · 2026-2

## Contenido

| Archivo | Qué es |
|---|---|
| `Modelo_Fisico_Entrega_Final.pdf` | Documento completo en A3: portada y los cuatro diagramas de área. |
| `area1.dot` … `area4.dot` | **Archivos fuente** del modelo, en formato Graphviz DOT. Son editables en texto plano y vuelven a generar los diagramas. |
| `area1.svg` … `area4.svg` | Diagramas vectoriales, escalables sin pérdida. |
| `area1.png` … `area4.png` | Diagramas en mapa de bits, para insertar en documentos. |
| `gen_fisico.py` | Script que genera todo lo anterior leyendo `information_schema` de la base ya instalada. |

## Cómo se generó

Los diagramas no se dibujaron a mano: se derivan del esquema realmente implementado
en MySQL. Eso garantiza que lo documentado y lo instalado coinciden.

```bash
mysql < scripts/ejecutar_todo.sql     # instala la base
python3 gen_fisico.py                 # lee information_schema y regenera .dot, .svg y .png
python3 mkpdf.py                      # arma el PDF en A3
```

## Qué muestra cada tabla

Nombre y motor de almacenamiento en la cabecera; por cada columna, el tipo de dato
exacto de MySQL, la nulabilidad y las marcas de clave. Debajo, los índices con su
nombre real y las columnas que los componen, y los disparadores asociados a la tabla.

Marcas: **PK** clave primaria · **FK** clave foránea · **UQ** restricción única ·
**AI** auto incremental · **GEN** columna generada.

## Diferencia con el modelo lógico

El modelo lógico (`modelos/logico/`) presenta entidades, atributos y relaciones sin
atarse a un gestor concreto. Este modelo físico añade lo que es propio de la
implementación en MySQL 8: tipos de dato con su precisión, nulabilidad, motor InnoDB,
juego de caracteres utf8mb4, nombres reales de índices y restricciones, columnas
auto incrementales y generadas, y los disparadores que hacen cumplir las reglas de
negocio dentro de la base.

## Resumen del esquema

24 tablas · 26 llaves foráneas · 67 índices · 12 disparadores
4 vistas · 3 funciones · 26 procedimientos almacenados
