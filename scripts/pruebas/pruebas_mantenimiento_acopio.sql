-- Archivo: pruebas_mantenimiento_acopio.sql
-- Autor: Bujaico
-- Pruebas de mantenimiento de acopio y embarque

SET NAMES utf8mb4;
USE agro_trazabilidad;

CREATE TEMPORARY TABLE IF NOT EXISTS tmp_resultado_pruebas (
    n INT AUTO_INCREMENT PRIMARY KEY,
    modulo VARCHAR(10) NOT NULL,
    prueba VARCHAR(160) NOT NULL,
    resultado VARCHAR(4) NOT NULL,
    detalle VARCHAR(300) NULL
);

DELIMITER $$
DROP PROCEDURE IF EXISTS sp_pruebas_mantenimiento_acopio $$
CREATE PROCEDURE sp_pruebas_mantenimiento_acopio()
BEGIN
    DECLARE v_calibre INT UNSIGNED;
    DECLARE v_destino INT UNSIGNED;
    DECLARE v_tarifa BIGINT UNSIGNED;
    DECLARE v_naviera INT UNSIGNED;
    DECLARE v_puerto1 INT UNSIGNED;
    DECLARE v_puerto2 INT UNSIGNED;
    DECLARE v_contenedor BIGINT UNSIGNED;
    DECLARE v_embarque BIGINT UNSIGNED;
    DECLARE v_otro INT UNSIGNED;
    DECLARE v_otro_big BIGINT UNSIGNED;
    DECLARE v_despachado BIGINT UNSIGNED;
    DECLARE v_numero VARCHAR(20);
    DECLARE v_tag VARCHAR(15);
    DECLARE v_error INT DEFAULT 0;
    DECLARE v_mensaje VARCHAR(300);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        ROLLBACK;
        INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
        VALUES ('MANT_ACOP', 'Error inesperado en mantenimiento', 'FAIL', v_mensaje);
    END;

    SET v_tag = CONCAT('TST-M-', LEFT(UUID(), 8));
    START TRANSACTION;

    -- Calibre
    CALL sp_mantenimiento_calibre('INSERT', v_calibre, CONCAT(v_tag, '-C'), 'Calibre de prueba');
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Registrar calibre',
        IF(EXISTS (SELECT 1 FROM calibre WHERE id_calibre = v_calibre
                   AND codigo = CONCAT(v_tag, '-C') AND descripcion = 'Calibre de prueba'), 'PASS', 'FAIL'), NULL);

    CALL sp_mantenimiento_calibre('UPDATE', v_calibre, CONCAT(v_tag, '-C2'), 'Calibre modificado');
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Modificar calibre',
        IF(EXISTS (SELECT 1 FROM calibre WHERE id_calibre = v_calibre
                   AND codigo = CONCAT(v_tag, '-C2') AND descripcion = 'Calibre modificado'), 'PASS', 'FAIL'), NULL);

    SET v_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR 1062 SET v_error = 1;
        CALL sp_mantenimiento_calibre('INSERT', v_otro, CONCAT(v_tag, '-C2'), NULL);
    END;
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Rechazar calibre repetido', IF(v_error = 1, 'PASS', 'FAIL'), 'Codigo unico');

    -- Destino comercial
    CALL sp_mantenimiento_destino_comercial('INSERT', v_destino, CONCAT(v_tag, '-D'), 'Destino de prueba');
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Registrar destino comercial',
        IF(EXISTS (SELECT 1 FROM destino_comercial WHERE id_destino_comercial = v_destino
                   AND nombre = CONCAT(v_tag, '-D') AND descripcion = 'Destino de prueba'), 'PASS', 'FAIL'), NULL);

    CALL sp_mantenimiento_destino_comercial('UPDATE', v_destino, CONCAT(v_tag, '-D2'), 'Destino modificado');
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Modificar destino comercial',
        IF(EXISTS (SELECT 1 FROM destino_comercial WHERE id_destino_comercial = v_destino
                   AND nombre = CONCAT(v_tag, '-D2') AND descripcion = 'Destino modificado'), 'PASS', 'FAIL'), NULL);

    SET v_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR 1062 SET v_error = 1;
        CALL sp_mantenimiento_destino_comercial('INSERT', v_otro, CONCAT(v_tag, '-D2'), NULL);
    END;
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Rechazar destino repetido', IF(v_error = 1, 'PASS', 'FAIL'), 'Nombre unico');

    -- Tarifa
    CALL sp_mantenimiento_tarifa('INSERT', v_tarifa, v_calibre, v_destino, 5.00, '2030-01-01', '2030-06-30');
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Registrar tarifa',
        IF(EXISTS (SELECT 1 FROM tarifa WHERE id_tarifa = v_tarifa AND id_calibre = v_calibre
                   AND id_destino_comercial = v_destino AND precio_kg_pen = 5.00
                   AND vigencia_desde = '2030-01-01' AND vigencia_hasta = '2030-06-30'), 'PASS', 'FAIL'), NULL);

    CALL sp_mantenimiento_tarifa('UPDATE', v_tarifa, v_calibre, v_destino, 6.00, '2030-01-01', '2030-06-30');
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Modificar tarifa',
        IF(EXISTS (SELECT 1 FROM tarifa WHERE id_tarifa = v_tarifa AND precio_kg_pen = 6.00), 'PASS', 'FAIL'), NULL);

    SET v_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLSTATE '45000' SET v_error = 1;
        CALL sp_mantenimiento_tarifa('INSERT', v_otro_big, v_calibre, v_destino, 7.00, '2030-05-01', '2030-12-31');
    END;
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Rechazar tarifas superpuestas', IF(v_error = 1, 'PASS', 'FAIL'), 'Vigencias cruzadas');

    SET v_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR 3819 SET v_error = 1;
        CALL sp_mantenimiento_tarifa('INSERT', v_otro_big, v_calibre, v_destino, -1.00, '2031-01-01', NULL);
    END;
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Rechazar precio negativo', IF(v_error = 1, 'PASS', 'FAIL'), 'Precio mayor que cero');

    -- Naviera
    CALL sp_mantenimiento_naviera('INSERT', v_naviera, CONCAT(v_tag, '-N'));
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Registrar naviera',
        IF(EXISTS (SELECT 1 FROM naviera WHERE id_naviera = v_naviera AND nombre = CONCAT(v_tag, '-N')), 'PASS', 'FAIL'), NULL);

    CALL sp_mantenimiento_naviera('UPDATE', v_naviera, CONCAT(v_tag, '-N2'));
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Modificar naviera',
        IF(EXISTS (SELECT 1 FROM naviera WHERE id_naviera = v_naviera AND nombre = CONCAT(v_tag, '-N2')), 'PASS', 'FAIL'), NULL);

    SET v_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR 1062 SET v_error = 1;
        CALL sp_mantenimiento_naviera('INSERT', v_otro, CONCAT(v_tag, '-N2'));
    END;
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Rechazar naviera repetida', IF(v_error = 1, 'PASS', 'FAIL'), 'Nombre unico');

    -- Puerto
    CALL sp_mantenimiento_puerto('INSERT', v_puerto1, CONCAT(v_tag, '-P1'), 'PE');
    CALL sp_mantenimiento_puerto('INSERT', v_puerto2, CONCAT(v_tag, '-P2'), 'US');
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Registrar puerto',
        IF(EXISTS (SELECT 1 FROM puerto WHERE id_puerto = v_puerto1 AND nombre = CONCAT(v_tag, '-P1') AND pais = 'PE')
           AND EXISTS (SELECT 1 FROM puerto WHERE id_puerto = v_puerto2 AND nombre = CONCAT(v_tag, '-P2') AND pais = 'US'), 'PASS', 'FAIL'), NULL);

    CALL sp_mantenimiento_puerto('UPDATE', v_puerto1, CONCAT(v_tag, '-P3'), 'PE');
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Modificar puerto',
        IF(EXISTS (SELECT 1 FROM puerto WHERE id_puerto = v_puerto1 AND nombre = CONCAT(v_tag, '-P3') AND pais = 'PE'), 'PASS', 'FAIL'), NULL);

    SET v_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR 1062 SET v_error = 1;
        CALL sp_mantenimiento_puerto('INSERT', v_otro, CONCAT(v_tag, '-P3'), 'PE');
    END;
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Rechazar puerto repetido', IF(v_error = 1, 'PASS', 'FAIL'), 'Nombre y pais unicos');

    -- Contenedor
    CALL sp_mantenimiento_contenedor('INSERT', v_contenedor, CONCAT(v_tag, '-X'));
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Registrar contenedor',
        IF(EXISTS (SELECT 1 FROM contenedor_maritimo WHERE id_contenedor = v_contenedor
                   AND numero_contenedor = CONCAT(v_tag, '-X') AND estado = 'PLANIFICADO'), 'PASS', 'FAIL'), NULL);

    CALL sp_mantenimiento_contenedor('UPDATE', v_contenedor, CONCAT(v_tag, '-X2'));
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Modificar contenedor',
        IF(EXISTS (SELECT 1 FROM contenedor_maritimo WHERE id_contenedor = v_contenedor
                   AND numero_contenedor = CONCAT(v_tag, '-X2') AND estado = 'PLANIFICADO'), 'PASS', 'FAIL'), NULL);

    SET v_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR 1062 SET v_error = 1;
        CALL sp_mantenimiento_contenedor('INSERT', v_otro_big, CONCAT(v_tag, '-X2'));
    END;
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Rechazar contenedor repetido', IF(v_error = 1, 'PASS', 'FAIL'), 'Numero unico');

    -- Verificar el bloqueo con un contenedor despachado de la carga inicial.
    -- Se usa su mismo numero para no cambiar los datos existentes.
    SELECT MIN(id_contenedor) INTO v_despachado
    FROM contenedor_maritimo WHERE estado = 'DESPACHADO';
    SET v_error = 0;
    IF v_despachado IS NOT NULL THEN
        SELECT numero_contenedor INTO v_numero FROM contenedor_maritimo WHERE id_contenedor = v_despachado;
        BEGIN
            DECLARE CONTINUE HANDLER FOR SQLSTATE '45000' SET v_error = 1;
            CALL sp_mantenimiento_contenedor('UPDATE', v_despachado, v_numero);
        END;
    END IF;
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Rechazar modificacion de contenedor despachado',
        IF(v_error = 1, 'PASS', 'FAIL'), IF(v_despachado IS NULL, 'No hay contenedor despachado en la carga', 'Debe quedar bloqueado'));

    -- Embarque
    CALL sp_mantenimiento_embarque('INSERT', v_embarque, CONCAT(v_tag, '-E'), v_naviera, v_puerto1, v_puerto2, 5.00, 7.00, '2030-01-01 08:00:00');
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Registrar embarque',
        IF(EXISTS (SELECT 1 FROM embarque_maritimo WHERE id_embarque = v_embarque
                   AND codigo_embarque = CONCAT(v_tag, '-E') AND id_naviera = v_naviera
                   AND id_puerto_salida = v_puerto1 AND id_puerto_destino = v_puerto2
                   AND temperatura_min_c = 5.00 AND temperatura_max_c = 7.00
                   AND fecha_programada = '2030-01-01 08:00:00' AND fecha_zarpe IS NULL), 'PASS', 'FAIL'), NULL);

    CALL sp_mantenimiento_embarque('UPDATE', v_embarque, CONCAT(v_tag, '-E2'), v_naviera, v_puerto1, v_puerto2, 4.00, 8.00, '2030-01-02 08:00:00');
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Modificar embarque',
        IF(EXISTS (SELECT 1 FROM embarque_maritimo WHERE id_embarque = v_embarque
                   AND codigo_embarque = CONCAT(v_tag, '-E2') AND temperatura_min_c = 4.00
                   AND temperatura_max_c = 8.00 AND fecha_programada = '2030-01-02 08:00:00'), 'PASS', 'FAIL'), NULL);

    SET v_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR 3819 SET v_error = 1;
        CALL sp_mantenimiento_embarque('INSERT', v_otro_big, CONCAT(v_tag, '-E3'), v_naviera, v_puerto1, v_puerto2, 9.00, 4.00, '2030-01-01 08:00:00');
    END;
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Rechazar temperaturas invalidas', IF(v_error = 1, 'PASS', 'FAIL'), 'Minima no puede superar la maxima');

    SET v_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR 3819 SET v_error = 1;
        CALL sp_mantenimiento_embarque('INSERT', v_otro_big, CONCAT(v_tag, '-E4'), v_naviera, v_puerto1, v_puerto1, 5.00, 7.00, '2030-01-01 08:00:00');
    END;
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Rechazar puertos iguales', IF(v_error = 1, 'PASS', 'FAIL'), 'Salida y destino deben ser distintos');

    -- Simular el zarpe del embarque de prueba
    UPDATE embarque_maritimo SET fecha_zarpe = '2030-01-02 09:00:00' WHERE id_embarque = v_embarque;
    SET v_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLSTATE '45000' SET v_error = 1;
        CALL sp_mantenimiento_embarque('UPDATE', v_embarque, CONCAT(v_tag, '-E5'), v_naviera, v_puerto1, v_puerto2, 4.00, 8.00, '2030-01-03 08:00:00');
    END;
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Rechazar modificacion de embarque zarpado', IF(v_error = 1, 'PASS', 'FAIL'), 'Debe quedar bloqueado');

    -- Borrar solo los registros de esta prueba
    DELETE FROM embarque_maritimo WHERE codigo_embarque LIKE CONCAT(v_tag, '-%');
    DELETE FROM contenedor_maritimo WHERE numero_contenedor LIKE CONCAT(v_tag, '-%');
    DELETE FROM tarifa WHERE id_calibre = v_calibre AND id_destino_comercial = v_destino;
    DELETE FROM puerto WHERE nombre LIKE CONCAT(v_tag, '-%');
    DELETE FROM naviera WHERE nombre LIKE CONCAT(v_tag, '-%');
    DELETE FROM destino_comercial WHERE nombre LIKE CONCAT(v_tag, '-%');
    DELETE FROM calibre WHERE codigo LIKE CONCAT(v_tag, '-%');

    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_ACOP', 'Limpieza de registros de mantenimiento',
        IF(NOT EXISTS (SELECT 1 FROM calibre WHERE codigo LIKE CONCAT(v_tag, '-%'))
           AND NOT EXISTS (SELECT 1 FROM destino_comercial WHERE nombre LIKE CONCAT(v_tag, '-%'))
           AND NOT EXISTS (SELECT 1 FROM tarifa WHERE id_calibre = v_calibre AND id_destino_comercial = v_destino)
           AND NOT EXISTS (SELECT 1 FROM naviera WHERE nombre LIKE CONCAT(v_tag, '-%'))
           AND NOT EXISTS (SELECT 1 FROM puerto WHERE nombre LIKE CONCAT(v_tag, '-%'))
           AND NOT EXISTS (SELECT 1 FROM contenedor_maritimo WHERE numero_contenedor LIKE CONCAT(v_tag, '-%'))
           AND NOT EXISTS (SELECT 1 FROM embarque_maritimo WHERE codigo_embarque LIKE CONCAT(v_tag, '-%')), 'PASS', 'FAIL'), NULL);
    COMMIT;
END $$
DELIMITER ;

CALL sp_pruebas_mantenimiento_acopio();

SELECT prueba, resultado, detalle FROM tmp_resultado_pruebas
WHERE modulo = 'MANT_ACOP' ORDER BY n;

DROP PROCEDURE IF EXISTS sp_pruebas_mantenimiento_acopio;
