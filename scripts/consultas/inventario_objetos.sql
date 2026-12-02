-- Archivo: inventario_objetos.sql
-- Autor: Pacara
-- Finalidad: listar todos los objetos de la base para el informe tecnico.
-- Uso: mysql -u root -p --default-character-set=utf8mb4 agro_trazabilidad < inventario_objetos.sql

SET NAMES utf8mb4;
USE agro_trazabilidad;

-- 1. Tablas con su motor y numero de columnas
SELECT t.table_name AS tabla,
       t.engine AS motor,
       COUNT(c.column_name) AS columnas,
       t.table_rows AS filas_aproximadas
FROM information_schema.tables t
LEFT JOIN information_schema.columns c
       ON c.table_schema = t.table_schema
      AND c.table_name = t.table_name
WHERE t.table_schema = 'agro_trazabilidad'
  AND t.table_type = 'BASE TABLE'
GROUP BY t.table_name, t.engine, t.table_rows
ORDER BY t.table_name;

-- 2. Indices y restricciones (PK, UNIQUE, FK, CHECK, indices)
SELECT tc.table_name AS tabla,
       tc.constraint_name AS restriccion,
       tc.constraint_type AS tipo,
       GROUP_CONCAT(kcu.column_name ORDER BY kcu.ordinal_position) AS columnas,
       kcu.referenced_table_name AS tabla_referenciada
FROM information_schema.table_constraints tc
LEFT JOIN information_schema.key_column_usage kcu
       ON kcu.constraint_schema = tc.constraint_schema
      AND kcu.constraint_name = tc.constraint_name
      AND kcu.table_name = tc.table_name
WHERE tc.table_schema = 'agro_trazabilidad'
GROUP BY tc.table_name, tc.constraint_name, tc.constraint_type, kcu.referenced_table_name
ORDER BY tc.table_name, tc.constraint_type, tc.constraint_name;

-- 3. Indices secundarios (incluye los creados con KEY y SPATIAL INDEX)
SELECT table_name AS tabla,
       index_name AS indice,
       GROUP_CONCAT(column_name ORDER BY seq_in_index) AS columnas,
       IF(non_unique = 0, 'UNICO', 'NO UNICO') AS tipo
FROM information_schema.statistics
WHERE table_schema = 'agro_trazabilidad'
  AND index_name <> 'PRIMARY'
GROUP BY table_name, index_name, non_unique
ORDER BY table_name, index_name;

-- 4. Vistas
SELECT table_name AS vista, definer, security_type
FROM information_schema.views
WHERE table_schema = 'agro_trazabilidad'
ORDER BY table_name;

-- 5. Funciones y procedimientos almacenados
SELECT routine_type AS tipo,
       routine_name AS objeto,
       IF(routine_definition IS NULL, 'NO DISPONIBLE', 'OK') AS definicion
FROM information_schema.routines
WHERE routine_schema = 'agro_trazabilidad'
ORDER BY routine_type, routine_name;

-- 6. Triggers
SELECT trigger_name AS trigger_name,
       event_object_table AS tabla,
       action_timing AS momento,
       event_manipulation AS evento,
       action_order AS orden
FROM information_schema.triggers
WHERE trigger_schema = 'agro_trazabilidad'
ORDER BY event_object_table, action_timing, event_manipulation, action_order;

-- 7. Conteo resumen
SELECT 'tablas' AS objeto, COUNT(*) AS cantidad
FROM information_schema.tables
WHERE table_schema = 'agro_trazabilidad' AND table_type = 'BASE TABLE'
UNION ALL
SELECT 'vistas', COUNT(*) FROM information_schema.views
WHERE table_schema = 'agro_trazabilidad'
UNION ALL
SELECT 'procedimientos', COUNT(*) FROM information_schema.routines
WHERE routine_schema = 'agro_trazabilidad' AND routine_type = 'PROCEDURE'
UNION ALL
SELECT 'funciones', COUNT(*) FROM information_schema.routines
WHERE routine_schema = 'agro_trazabilidad' AND routine_type = 'FUNCTION'
UNION ALL
SELECT 'triggers', COUNT(*) FROM information_schema.triggers
WHERE trigger_schema = 'agro_trazabilidad';
