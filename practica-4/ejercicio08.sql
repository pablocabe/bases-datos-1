/* Crear un Trigger de modo que al insertar un dato en la tabla Appointment, se
actualice la cantidad de appointments del paciente, la fecha de actualización y el
usuario responsable de la misma (actualiza la tabla APPOINTMENTS_PER_PATIENT).​
Para el campo user, guardar únicamente el nombre de usuario, sin el host. */

-- No hace falta un manejador de excepciones en el trigger:
-- si falla, MySQL hace rollback de la sentencia que lo disparó.

DELIMITER //

-- CREATE DEFINER=`root`@`localhost` TRIGGER `update_appointment_after_insert`
CREATE TRIGGER update_appointment_after_insert
AFTER INSERT ON appointment
FOR EACH ROW
BEGIN
    DECLARE existing_count integer
    -- Si existe la fila del paciente en la tabla auxiliar, se actualiza
    SELECT count_appointments INTO existing_count
    FROM APPOINTMENTS_PER_PATIENT
    WHERE patient_id = NEW.patient_id
    LIMIT 1;

    IF existing_count IS NOT NULL THEN
        UPDATE APPOINTMENTS_PER_PATIENT
        SET count_appointments = count_appointments + 1, // anomalias = anomalias + if (new.limite = T,1,0)
            -- Mati hizo:
            -- count_appointments = (SELECT COUNT(*) FROM appointment a WHERE a.patient_id = NEW.patient_id),
            last_update = NOW(),
            user = CURRENT_USER()
        WHERE patient_id = NEW.patient_id;
    -- Si no existe la fila del paciente en la tabla auxiliar
    ELSE
        INSERT INTO APPOINTMENTS_PER_PATIENT (
            patient_id, count_appointments, last_update, user
        ) VALUES (
            NEW.patient_id, 1, NOW(), SUBSTRING_INDEX(USER(), '@', 1)
        );
    END IF;
END //

DELIMITER ;
