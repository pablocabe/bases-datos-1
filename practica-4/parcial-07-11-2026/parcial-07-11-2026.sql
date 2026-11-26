DELIMITER //

CREATE TRIGGER update_resumen_pozo
AFTER INSERT ON MEDICION_MONITOREO
FOR EACH ROW
BEGIN
    UPDATE RESUMEN_POZO
    SET total_monitoreos = total_monitoreos + 1,
        ultima_actualizacion = NOW(),
        anomalias_detectadas = anomalias_detectadas + IF(NEW.supera_limite = 'T', 1, 0)
    WHERE id_pozo = NEW.id_pozo;
END //

DELIMITER ;