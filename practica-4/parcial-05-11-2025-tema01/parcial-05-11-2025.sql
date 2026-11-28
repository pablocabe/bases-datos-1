DELIMITER //

CREATE TRIGGER registrar_facturacion
AFTER UPDATE ON VIAJE
FOR EACH ROW
BEGIN
    IF OLD.finalizado = false AND NEW.finalizado = true THEN
        INSERT INTO FACTURA(id_viaje, monto, fecha_emision)
        VALUES(NEW.id_viaje, NEW.costo_viaje, CURDATE());
    END IF;
END //

DELIMITER ;