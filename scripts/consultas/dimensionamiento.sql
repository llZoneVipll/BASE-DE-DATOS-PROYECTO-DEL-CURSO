-- Archivo: dimensionamiento.sql
-- Autor: Pacara
-- Finalidad: medir filas y tamano real por tabla para el dimensionamiento.
-- Uso: mysql -u root -p --default-character-set=utf8mb4 agro_trazabilidad < dimensionamiento.sql

SET NAMES utf8mb4;
USE agro_trazabilidad;

-- 1. Tamano por tabla (datos + indices) sobre la instancia actual
SELECT table_name AS tabla,
       table_rows AS filas_aproximadas,
       avg_row_length AS bytes_promedio_fila,
       data_length AS datos_bytes,
       index_length AS indices_bytes,
       data_length + index_length AS total_bytes,
       ROUND((data_length + index_length) / 1024 / 1024, 3) AS total_mb
FROM information_schema.tables
WHERE table_schema = 'agro_trazabilidad'
  AND table_type = 'BASE TABLE'
ORDER BY (data_length + index_length) DESC;

-- 2. Tamano por indice (usa las estadisticas de InnoDB)
SELECT database_name AS base,
       table_name AS tabla,
       index_name AS indice,
       ROUND(SUM(stat_value) * @@innodb_page_size / 1024 / 1024, 3) AS tamano_mb
FROM mysql.innodb_index_stats
WHERE database_name = 'agro_trazabilidad'
  AND stat_name = 'size'
GROUP BY database_name, table_name, index_name
ORDER BY tabla, indice;

-- 3. Filas reales de las tablas que crecen por campana
SELECT 'ticket_acopio' AS tabla, COUNT(*) AS filas FROM ticket_acopio
UNION ALL SELECT 'control_calidad', COUNT(*) FROM control_calidad
UNION ALL SELECT 'liquidacion', COUNT(*) FROM liquidacion
UNION ALL SELECT 'tratamiento_fitosanitario', COUNT(*) FROM tratamiento_fitosanitario
UNION ALL SELECT 'inspeccion_pre_cosecha', COUNT(*) FROM inspeccion_pre_cosecha
UNION ALL SELECT 'pallet', COUNT(*) FROM pallet
UNION ALL SELECT 'ticket_pallet', COUNT(*) FROM ticket_pallet
UNION ALL SELECT 'consolidacion', COUNT(*) FROM consolidacion
UNION ALL SELECT 'contenedor_maritimo', COUNT(*) FROM contenedor_maritimo;

-- 4. Tamano total de la base
SELECT table_schema AS base,
       COUNT(*) AS tablas,
       ROUND(SUM(data_length + index_length) / 1024 / 1024, 3) AS total_mb
FROM information_schema.tables
WHERE table_schema = 'agro_trazabilidad'
GROUP BY table_schema;
