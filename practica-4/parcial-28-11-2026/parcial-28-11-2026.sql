# Así lo hice yo, está mal

DELIMITER //

CREATE PROCEDURE sp_AutorizarUsuario (IN p_caratula VARCHAR (255), IN p_DNI INT)
BEGIN
    
    DECLARE idExpedienteAux INT;
    DECLARE idUsuarioAux INT;
    
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
    END;

    START TRANSACTION;
    
    IF NOT EXISTS (
        SELECT idExpediente, idUsuario
        INTO idExpedienteAux, idUsuarioAux
        FROM Expediente e
        INNER JOIN Autorizacion a
        INNER JOIN Usuario u
        ON e.idExpediente = a.idExpediente
        ON a.idUsuario = u.idUsuario
        WHERE p_caratula = caratula AND p_DNI = DNI
    ) THEN
        INSERT INTO Autorizado(idExpediente, idUsuario)
        VALUES(idExpedienteAux, idUsuarioAux);
    END IF;

    COMMIT;

END //

DELIMITER ;