DELIMITER //

CREATE PROCEDURE 'agregar_siniestro' (IN póliza int, IN descripcion_siniestro varchar (45), IN taller int, IN perito int,
                                      IN nombre_perito varchar (30), IN apellido_perito varchar (30), IN evaluacion varchar (30))
BEGIN

    DECLARE fecha_actual date;
    DECLARE ultimo_id int;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
    END;

    START TRANSACTION;

    SET fecha_actual = CURDATE();

    INSERT INTO siniestro(fecha_denuncia, descripcion_siniestro, #taller, #póliza)
    VALUES(fecha_actual, descripcion_siniestro, taller, póliza);

    -- Tomo el ID autoincremental insertado en #siniestro
    SET ultimo_id = LAST_INSERT_ID();

    INSERT INTO perito(#perito, nombre_perito, apellido_perito)
    VALUES(perito, nombre_perito, apellido_perito);

    INSERT INTO peritaje(fecha_peritaje, #perito, #siniestro, evaluacion)
    VALUES(fecha_actual, perito, ultimo_id, evaluacion);

    COMMIT;

END //

DELIMITER ; 