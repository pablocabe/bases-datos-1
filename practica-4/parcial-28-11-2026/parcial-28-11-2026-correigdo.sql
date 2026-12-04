# Versión corregida

DELIMITER //

CREATE PROCEDURE sp_AutorizarUsuario (
    IN p_caratula VARCHAR(255),
    IN p_DNI VARCHAR(20)
)
BEGIN
    DECLARE v_idExpediente INT;
    DECLARE v_idUsuario INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT idExpediente INTO v_idExpediente
    FROM Expediente
    WHERE Caratula = p_caratula;

    SELECT idUsuario INTO v_idUsuario
    FROM Usuario
    WHERE DNI = p_DNI;

    IF NOT EXISTS (
        SELECT 1
        FROM Autorizado
        WHERE idExpediente = v_idExpediente
          AND idUsuario = v_idUsuario
    ) THEN
        INSERT INTO Autorizado (idExpediente, idUsuario)
        VALUES (v_idExpediente, v_idUsuario);
    END IF;

    COMMIT;
END //

DELIMITER ;

-- Ejemplo de uso:
-- CALL sp_AutorizarUsuario('Pérez c/ Gómez s/ daños', '30123456');