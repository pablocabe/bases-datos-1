DELIMITER //

CREATE PROCEDURE nuevo_chofer (IN dni int, IN licencia_desde DATE, IN licencia_hasta DATE)

BEGIN
    DECLARE nombre_chofer VARCHAR(50);
    DECLARE telefono_chofer VARCHAR(50);
    DECLARE direccion_chofer VARCHAR(50);

    SELECT nombre, telefono, direccion
    INTO nombre_chofer, telefono_chofer, direccion_chofer
    FROM DUEÑO d
    WHERE d.dni = dni;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION;
    BEGIN
        ROLLBACK;
    END;

    START TRANSACTION;

    INSERT INTO CHOFER(nombre, telefono, direccion, fecha_licencia_desde, fecha_licencia_hasta, dni)
    VALUES(nombre_chofer, telefono_chofer, direccion_chofer, licencia_desde, licencia_hasta, dni);
END //

DELIMITER ;