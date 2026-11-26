DELIMITER //

CREATE TRIGGER add_oferta_historial
BEFORE UPDATE ON OFERTA
FOR EACH ROW
BEGIN
    IF new.monto > old.monto THEN
        INSERT INTO OFERTA_HISTORIAL(#oferente, #subasta, monto, fecha_oferta, fecha_auditoria)
        VALUES(OLD.#oferente, OLD.#subasta, OLD.monto, OLD.fecha_oferta, CURDATE());
    END IF; 

END //

DELIMITER ;