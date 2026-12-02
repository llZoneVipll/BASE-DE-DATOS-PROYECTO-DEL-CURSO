-- Archivo: pruebas_mantenimiento_campo.sql
-- Autor: Pacara
-- Pruebas de mantenimiento de catalogos de campo y control fitosanitario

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
DROP PROCEDURE IF EXISTS sp_pruebas_mantenimiento_campo $$
CREATE PROCEDURE sp_pruebas_mantenimiento_campo()
BEGIN
    DECLARE v_tipo_asoc INT UNSIGNED;
    DECLARE v_entidad INT UNSIGNED;
    DECLARE v_producto INT UNSIGNED;
    DECLARE v_inspector BIGINT UNSIGNED;
    DECLARE v_otro INT UNSIGNED;
    DECLARE v_otro_big BIGINT UNSIGNED;
    DECLARE v_ubigeo CHAR(6);
    DECLARE v_ubigeo_malo CHAR(6);
    DECLARE v_tag VARCHAR(15);
    DECLARE v_registro VARCHAR(60);
    DECLARE v_error INT DEFAULT 0;
    DECLARE v_mensaje VARCHAR(300);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        ROLLBACK;
        INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
        VALUES ('MANT_CAMP', 'Error inesperado en mantenimiento', 'FAIL', v_mensaje);
    END;

    SET v_tag = CONCAT('TST-MC-', LEFT(UUID(), 6));
    SET v_ubigeo = CONCAT('99', LPAD(CRC32(v_tag) % 10000, 4, '0'));
    SET v_registro = CONCAT(v_tag, '-SENASA');
    START TRANSACTION;

    -- Tipo de asociacion
    CALL sp_mantenimiento_tipo_asociacion('INSERT', v_tipo_asoc, CONCAT(v_tag, '-TA'));
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_CAMP', 'Registrar tipo de asociacion',
        IF(EXISTS (SELECT 1 FROM tipo_asociacion WHERE id_tipo_asociacion = v_tipo_asoc
                   AND nombre = CONCAT(v_tag, '-TA')), 'PASS', 'FAIL'), NULL);

    CALL sp_mantenimiento_tipo_asociacion('UPDATE', v_tipo_asoc, CONCAT(v_tag, '-TA2'));
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_CAMP', 'Modificar tipo de asociacion',
        IF(EXISTS (SELECT 1 FROM tipo_asociacion WHERE id_tipo_asociacion = v_tipo_asoc
                   AND nombre = CONCAT(v_tag, '-TA2')), 'PASS', 'FAIL'), NULL);

    SET v_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR 1062 SET v_error = 1;
        CALL sp_mantenimiento_tipo_asociacion('INSERT', v_otro, CONCAT(v_tag, '-TA2'));
    END;
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_CAMP', 'Rechazar tipo de asociacion repetido', IF(v_error = 1, 'PASS', 'FAIL'), 'Nombre unico');

    -- Entidad financiera
    CALL sp_mantenimiento_entidad_financiera('INSERT', v_entidad, CONCAT(v_tag, '-EF'));
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_CAMP', 'Registrar entidad financiera',
        IF(EXISTS (SELECT 1 FROM entidad_financiera WHERE id_entidad_financiera = v_entidad
                   AND nombre = CONCAT(v_tag, '-EF')), 'PASS', 'FAIL'), NULL);

    CALL sp_mantenimiento_entidad_financiera('UPDATE', v_entidad, CONCAT(v_tag, '-EF2'));
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_CAMP', 'Modificar entidad financiera',
        IF(EXISTS (SELECT 1 FROM entidad_financiera WHERE id_entidad_financiera = v_entidad
                   AND nombre = CONCAT(v_tag, '-EF2')), 'PASS', 'FAIL'), NULL);

    SET v_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR 1062 SET v_error = 1;
        CALL sp_mantenimiento_entidad_financiera('INSERT', v_otro, CONCAT(v_tag, '-EF2'));
    END;
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_CAMP', 'Rechazar entidad financiera repetida', IF(v_error = 1, 'PASS', 'FAIL'), 'Nombre unico');

    -- Ubigeo
    CALL sp_mantenimiento_ubigeo('INSERT', v_ubigeo, 'Departamento TST', 'Provincia TST', 'Distrito TST');
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_CAMP', 'Registrar ubigeo',
        IF(EXISTS (SELECT 1 FROM ubigeo WHERE codigo_ubigeo = v_ubigeo
                   AND departamento = 'Departamento TST' AND provincia = 'Provincia TST'
                   AND distrito = 'Distrito TST'), 'PASS', 'FAIL'), NULL);

    CALL sp_mantenimiento_ubigeo('UPDATE', v_ubigeo, 'Departamento TST2', 'Provincia TST2', 'Distrito TST2');
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_CAMP', 'Modificar ubigeo',
        IF(EXISTS (SELECT 1 FROM ubigeo WHERE codigo_ubigeo = v_ubigeo
                   AND departamento = 'Departamento TST2' AND provincia = 'Provincia TST2'
                   AND distrito = 'Distrito TST2'), 'PASS', 'FAIL'), NULL);

    SET v_ubigeo_malo = 'ABC123';
    SET v_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR 3819 SET v_error = 1;
        CALL sp_mantenimiento_ubigeo('INSERT', v_ubigeo_malo, 'X', 'Y', 'Z');
    END;
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_CAMP', 'Rechazar ubigeo con formato invalido', IF(v_error = 1, 'PASS', 'FAIL'), 'Solo 6 digitos');

    SET v_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR 1062 SET v_error = 1;
        CALL sp_mantenimiento_ubigeo('INSERT', v_ubigeo, 'X', 'Y', 'Z');
    END;
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_CAMP', 'Rechazar ubigeo repetido', IF(v_error = 1, 'PASS', 'FAIL'), 'Codigo de ubigeo unico');

    -- Producto fitosanitario
    CALL sp_mantenimiento_producto_fitosanitario('INSERT', v_producto,
        CONCAT(v_tag, '-PF'), v_registro, 21);
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_CAMP', 'Registrar producto fitosanitario',
        IF(EXISTS (SELECT 1 FROM producto_fitosanitario WHERE id_producto_fitosanitario = v_producto
                   AND nombre = CONCAT(v_tag, '-PF') AND registro_senasa = v_registro
                   AND periodo_carencia_dias = 21), 'PASS', 'FAIL'), NULL);

    SET v_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR 1062 SET v_error = 1;
        CALL sp_mantenimiento_producto_fitosanitario('INSERT', v_otro,
            CONCAT(v_tag, '-PF3'), v_registro, 10);
    END;
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_CAMP', 'Rechazar producto con registro SENASA repetido', IF(v_error = 1, 'PASS', 'FAIL'), 'Registro unico');

    CALL sp_mantenimiento_producto_fitosanitario('UPDATE', v_producto,
        CONCAT(v_tag, '-PF2'), '', 30);
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_CAMP', 'Modificar producto fitosanitario',
        IF(EXISTS (SELECT 1 FROM producto_fitosanitario WHERE id_producto_fitosanitario = v_producto
                   AND nombre = CONCAT(v_tag, '-PF2') AND registro_senasa IS NULL
                   AND periodo_carencia_dias = 30), 'PASS', 'FAIL'), 'Registro vacio se guarda como NULL');

    SET v_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR 1062 SET v_error = 1;
        CALL sp_mantenimiento_producto_fitosanitario('INSERT', v_otro,
            CONCAT(v_tag, '-PF2'), NULL, 10);
    END;
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_CAMP', 'Rechazar producto con nombre repetido', IF(v_error = 1, 'PASS', 'FAIL'), 'Nombre unico');

    -- Inspector
    CALL sp_mantenimiento_inspector('INSERT', v_inspector,
        CONCAT(v_tag, '-DOC'), 'Inspector de prueba', TRUE);
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_CAMP', 'Registrar inspector',
        IF(EXISTS (SELECT 1 FROM inspector WHERE id_inspector = v_inspector
                   AND numero_documento = CONCAT(v_tag, '-DOC')
                   AND nombre_completo = 'Inspector de prueba'
                   AND autorizado = TRUE), 'PASS', 'FAIL'), NULL);

    CALL sp_mantenimiento_inspector('UPDATE', v_inspector,
        CONCAT(v_tag, '-DOC2'), 'Inspector de prueba 2', FALSE);
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_CAMP', 'Modificar inspector',
        IF(EXISTS (SELECT 1 FROM inspector WHERE id_inspector = v_inspector
                   AND numero_documento = CONCAT(v_tag, '-DOC2')
                   AND nombre_completo = 'Inspector de prueba 2'
                   AND autorizado = FALSE), 'PASS', 'FAIL'), 'Se puede revocar la autorizacion');

    SET v_error = 0;
    BEGIN
        DECLARE CONTINUE HANDLER FOR 1062 SET v_error = 1;
        CALL sp_mantenimiento_inspector('INSERT', v_otro_big,
            CONCAT(v_tag, '-DOC2'), 'Inspector duplicado', TRUE);
    END;
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_CAMP', 'Rechazar inspector con documento repetido', IF(v_error = 1, 'PASS', 'FAIL'), 'Documento unico');

    -- Borrar solo los registros de esta prueba
    DELETE FROM inspector WHERE numero_documento LIKE CONCAT(v_tag, '-%');
    DELETE FROM producto_fitosanitario WHERE nombre LIKE CONCAT(v_tag, '-%');
    DELETE FROM ubigeo WHERE codigo_ubigeo = v_ubigeo;
    DELETE FROM entidad_financiera WHERE nombre LIKE CONCAT(v_tag, '-%');
    DELETE FROM tipo_asociacion WHERE nombre LIKE CONCAT(v_tag, '-%');

    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('MANT_CAMP', 'Limpieza de registros de mantenimiento',
        IF(NOT EXISTS (SELECT 1 FROM tipo_asociacion WHERE nombre LIKE CONCAT(v_tag, '-%'))
           AND NOT EXISTS (SELECT 1 FROM entidad_financiera WHERE nombre LIKE CONCAT(v_tag, '-%'))
           AND NOT EXISTS (SELECT 1 FROM ubigeo WHERE codigo_ubigeo = v_ubigeo)
           AND NOT EXISTS (SELECT 1 FROM producto_fitosanitario WHERE nombre LIKE CONCAT(v_tag, '-%'))
           AND NOT EXISTS (SELECT 1 FROM inspector WHERE numero_documento LIKE CONCAT(v_tag, '-%')), 'PASS', 'FAIL'), NULL);
    COMMIT;
END $$
DELIMITER ;

CALL sp_pruebas_mantenimiento_campo();

SELECT prueba, resultado, detalle FROM tmp_resultado_pruebas
WHERE modulo = 'MANT_CAMP' ORDER BY n;

DROP PROCEDURE IF EXISTS sp_pruebas_mantenimiento_campo;
