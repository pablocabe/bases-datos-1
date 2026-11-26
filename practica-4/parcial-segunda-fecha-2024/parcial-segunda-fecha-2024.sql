DELIMITER //

CREATE TRIGGER 'update_puntaje_usuario'
AFTER INSERT ON envio
FOR EACH ROW
BEGIN
    UPDATE usuario
    SET puntaje = puntaje + 5
    WHERE #usuario = NEW.#usuario;
END; //

DELIMITER ;