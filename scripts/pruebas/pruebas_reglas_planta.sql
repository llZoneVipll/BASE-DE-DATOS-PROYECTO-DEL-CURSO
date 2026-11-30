-- =====================================================================
-- Archivo : pruebas/pruebas_reglas_planta.sql
-- Dueño   : Laurente
-- Contenido: Pruebas de los controles de ingreso a planta y de pago:
--            fruta en periodo de carencia, parcela sin certificacion vigente
--            en la fecha de cosecha, y productor sin datos de pago.
-- Los datos de prueba llevan el prefijo TST-R y se borran al terminar.
-- =====================================================================

SET NAMES utf8mb4;
USE agro_trazabilidad;

CREATE TEMPORARY TABLE IF NOT EXISTS tmp_resultado_pruebas (
    n INT AUTO_INCREMENT PRIMARY KEY,
    modulo VARCHAR(10) NOT NULL,
    prueba VARCHAR(160) NOT NULL,
    resultado VARCHAR(4) NOT NULL,
    detalle VARCHAR(300) NULL
);

DELIMITER //

DROP PROCEDURE IF EXISTS sp_tmp_pruebas_reglas_planta//
CREATE PROCEDURE sp_tmp_pruebas_reglas_planta()
BEGIN
    DECLARE v_err INT DEFAULT 0;
    DECLARE v_msg VARCHAR(300) DEFAULT NULL;
    DECLARE v_prod BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_parc BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_lote BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_inspector BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_banco INT UNSIGNED DEFAULT NULL;
    DECLARE v_cal INT UNSIGNED DEFAULT NULL;
    DECLARE v_dest INT UNSIGNED DEFAULT NULL;
    DECLARE v_prodfito INT UNSIGNED DEFAULT NULL;
    DECLARE v_ticket BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_trat BIGINT UNSIGNED DEFAULT NULL;
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
        SET v_err = 1;
    END;

    -- Limpieza previa
    DELETE li FROM liquidacion li JOIN ticket_acopio t ON t.id_ticket = li.id_ticket WHERE t.codigo_ticket LIKE 'TST-R-%';
    DELETE cc FROM control_calidad cc JOIN ticket_acopio t ON t.id_ticket = cc.id_ticket WHERE t.codigo_ticket LIKE 'TST-R-%';
    DELETE FROM ticket_acopio WHERE codigo_ticket LIKE 'TST-R-%';
    DELETE i FROM inspeccion_pre_cosecha i JOIN lote_agricola l ON l.id_lote = i.id_lote WHERE l.codigo_lote LIKE 'TST-R-%';
    DELETE tr FROM tratamiento_fitosanitario tr JOIN lote_agricola l ON l.id_lote = tr.id_lote WHERE l.codigo_lote LIKE 'TST-R-%';
    DELETE FROM lote_agricola WHERE codigo_lote LIKE 'TST-R-%';
    DELETE FROM certificacion WHERE codigo_certificacion LIKE 'TST-R-%';
    DELETE FROM parcela WHERE codigo_catastral LIKE 'TST-R-%';
    DELETE FROM productor WHERE numero_documento LIKE 'TST-R-%';

    -- Datos base: productor con datos de pago, parcela certificada y lote habilitado
    SELECT id_inspector INTO v_inspector FROM inspector WHERE autorizado = TRUE ORDER BY id_inspector LIMIT 1;
    SELECT MIN(id_entidad_financiera) INTO v_banco FROM entidad_financiera;
    SELECT id_calibre INTO v_cal FROM calibre WHERE codigo REGEXP '^[0-9]+$' ORDER BY CAST(codigo AS UNSIGNED) LIMIT 1;
    SELECT id_destino_comercial INTO v_dest FROM destino_comercial WHERE nombre = 'EXPORTACION';
    SELECT id_producto_fitosanitario INTO v_prodfito FROM producto_fitosanitario
    WHERE periodo_carencia_dias >= 7 ORDER BY id_producto_fitosanitario LIMIT 1;

    INSERT INTO productor (tipo_documento, numero_documento, nombre_completo, id_tipo_asociacion, id_entidad_financiera, numero_cuenta)
    VALUES ('DNI', 'TST-R-0001', 'Productor TST Reglas', (SELECT MIN(id_tipo_asociacion) FROM tipo_asociacion), v_banco, 'TST-CTA-R1');
    SET v_prod = LAST_INSERT_ID();
    INSERT INTO parcela (id_productor, codigo_catastral, codigo_ubigeo, sector_agricola, poligono)
    VALUES (v_prod, 'TST-R-PAR-001', '131201', 'Sector TST',
            ST_GeomFromText('POLYGON((-78.70 -8.40,-78.69 -8.40,-78.69 -8.41,-78.70 -8.41,-78.70 -8.40))', 4326, 'axis-order=long-lat'));
    SET v_parc = LAST_INSERT_ID();
    INSERT INTO certificacion (id_parcela, nombre, codigo_certificacion, entidad_certificadora, fecha_inicio, fecha_fin)
    VALUES (v_parc, 'GLOBALG.A.P.', 'TST-R-CERT-1', 'Certificadora TST', DATE_SUB(CURDATE(), INTERVAL 100 DAY), DATE_ADD(CURDATE(), INTERVAL 265 DAY));
    INSERT INTO lote_agricola (id_parcela, codigo_lote, especie, fecha_siembra) VALUES (v_parc, 'TST-R-L1', 'Palta', '2024-01-01');
    SET v_lote = LAST_INSERT_ID();
    INSERT INTO inspeccion_pre_cosecha (id_lote, id_inspector, fecha_inspeccion, resultado) VALUES (v_lote, v_inspector, NOW(), 'APROBADA');
    UPDATE lote_agricola SET estado = 'HABILITADO_PARA_COSECHA' WHERE id_lote = v_lote;

    -- R1. Un lote habilitado, certificado y sin carencia SI puede ingresar a planta
    SET v_err = 0, v_msg = NULL;
    CALL sp_registrar_ticket('TST-R-T1', v_lote, CURDATE(), NOW(), 'TST-001');
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('PLANTA', 'R1 Un lote habilitado, certificado y sin carencia ingresa a planta',
            IF(v_err = 0 AND EXISTS (SELECT 1 FROM ticket_acopio WHERE codigo_ticket = 'TST-R-T1'), 'PASS', 'FAIL'), COALESCE(v_msg, 'ok'));

    -- R2. No se recibe fruta de una parcela sin certificacion vigente en la fecha de cosecha
    SET v_err = 0, v_msg = NULL;
    CALL sp_registrar_ticket('TST-R-T2', v_lote, DATE_SUB(CURDATE(), INTERVAL 200 DAY), NOW(), 'TST-002');
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('PLANTA', 'R2 No se recibe fruta si la parcela no tenía certificación vigente ese día',
            IF(v_err = 1 AND v_msg LIKE '%certificacion%', 'PASS', 'FAIL'), COALESCE(v_msg, 'no hubo error'));

    -- R3. No se recibe fruta de un lote en periodo de carencia
    CALL sp_registrar_tratamiento(v_lote, v_prodfito, NOW(), 'TST', v_trat);
    SET v_err = 0, v_msg = NULL;
    CALL sp_registrar_ticket('TST-R-T3', v_lote, CURDATE(), NOW(), 'TST-003');
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('PLANTA', 'R3 No se recibe fruta de un lote en periodo de carencia',
            IF(v_err = 1 AND v_msg LIKE '%carencia%', 'PASS', 'FAIL'), COALESCE(v_msg, 'no hubo error'));

    -- R4. No se liquida a un productor sin entidad financiera o cuenta
    SET v_ticket = (SELECT id_ticket FROM ticket_acopio WHERE codigo_ticket = 'TST-R-T1');
    CALL sp_registrar_control_calidad(v_ticket, NOW(), 100, 5, 10, v_cal, v_dest);
    UPDATE productor SET numero_cuenta = NULL WHERE id_productor = v_prod;
    SET v_err = 0, v_msg = NULL;
    CALL sp_registrar_liquidacion(v_ticket, NOW());
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('PLANTA', 'R4 No se liquida a un productor sin entidad financiera o cuenta',
            IF(v_err = 1 AND v_msg LIKE '%datos de pago%', 'PASS', 'FAIL'), COALESCE(v_msg, 'no hubo error'));

    -- R5. Con los datos de pago completos, la liquidacion se registra
    UPDATE productor SET numero_cuenta = 'TST-CTA-R1' WHERE id_productor = v_prod;
    SET v_err = 0, v_msg = NULL;
    CALL sp_registrar_liquidacion(v_ticket, NOW());
    INSERT INTO tmp_resultado_pruebas (modulo, prueba, resultado, detalle)
    VALUES ('PLANTA', 'R5 Con datos de pago completos la liquidación se registra',
            IF(v_err = 0 AND EXISTS (SELECT 1 FROM liquidacion WHERE id_ticket = v_ticket), 'PASS', 'FAIL'), COALESCE(v_msg, 'ok'));

    -- Limpieza final
    DELETE li FROM liquidacion li JOIN ticket_acopio t ON t.id_ticket = li.id_ticket WHERE t.codigo_ticket LIKE 'TST-R-%';
    DELETE cc FROM control_calidad cc JOIN ticket_acopio t ON t.id_ticket = cc.id_ticket WHERE t.codigo_ticket LIKE 'TST-R-%';
    DELETE FROM ticket_acopio WHERE codigo_ticket LIKE 'TST-R-%';
    DELETE i FROM inspeccion_pre_cosecha i JOIN lote_agricola l ON l.id_lote = i.id_lote WHERE l.codigo_lote LIKE 'TST-R-%';
    DELETE tr FROM tratamiento_fitosanitario tr JOIN lote_agricola l ON l.id_lote = tr.id_lote WHERE l.codigo_lote LIKE 'TST-R-%';
    DELETE FROM lote_agricola WHERE codigo_lote LIKE 'TST-R-%';
    DELETE FROM certificacion WHERE codigo_certificacion LIKE 'TST-R-%';
    DELETE FROM parcela WHERE codigo_catastral LIKE 'TST-R-%';
    DELETE FROM productor WHERE numero_documento LIKE 'TST-R-%';
END//

DELIMITER ;

CALL sp_tmp_pruebas_reglas_planta();
DROP PROCEDURE IF EXISTS sp_tmp_pruebas_reglas_planta;

SELECT n, prueba, resultado, detalle FROM tmp_resultado_pruebas WHERE modulo = 'PLANTA' ORDER BY n;
