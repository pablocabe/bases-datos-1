/* Crear un stored procedure que sirva para agregar un appointment, junto el registro
de un doctor que lo atendió (medical_review) y un medicamento que se le recetó
(prescribed_medication), dentro de una sola transacción. El stored procedure debe
recibir los siguientes parámetros: patient_id, doctor_id, appointment_duration,
contact_phone y medication_name. El appointment_date será la fecha actual.
Los atributos restantes deben dejarse en NULL. */

DELIMITER //

CREATE PROCEDURE add_appointment (IN patient_id integer, IN doctor_id integer, IN appointment_duration integer, 
                                  IN contact_phone varchar(45), IN medication_name varchar (30))
BEGIN

    DECLARE appointment_date datetime; -- o date?
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
    END;


    START TRANSACTION;
    
    SET appointment_date = NOW(); -- o curdate?

    INSERT INTO appointment (patient_id, appointment_date, appointment_duration, contact_phone)
    VALUES (patient_id, appointment_date, appointment_duration, contact_phone);
    -- observations, payment_card quedan en NULL automáticamente?

    INSERT INTO medical_review (patient_id, appointment_date, doctor_id)
    VALUES (patient_id, appointment_date, doctor_id);

    INSERT INTO prescribed_medication (patient_id, appointment_date, medication_name)
    VALUES (patient_id, appointment_date, medication_name);

    COMMIT;
    
END;

DELIMITER ;