/* Crear un Stored Procedure que realice los siguientes pasos dentro de una transacción:

a.​ Realizar la siguiente consulta:
cada pacient (identificado por patient_id), calcule la cantidad de appointments que tiene registradas.
Registrar la fecha en la que se realiza esta carga y además del usuario con el se realiza.

b. Guardar el resultado de la consulta en un cursor.

c.​ Iterar el cursor e insertar los valores correspondientes en la tabla APPOINTMENTS_PER_PATIENT.
Tenga en cuenta que last_update es la fecha en que se realiza esta carga, es decir la fecha actual,
mientras que user es el usuario logueado actualmente, utilizar las correspondientes funciones para esto.
Para el campo user, guardar únicamente el nombre de usuario, sin el host. */

DELIMITER //

CREATE PROCEDURE insert_appointments_per_patient()
BEGIN
    DECLARE patient_id integer;
    DECLARE total_appointments integer;
    DECLARE fin integer default 0;
    
    DECLARE cursorb CURSOR FOR
        SELECT 
            p.patient_id,
            COUNT(a.appointment_date) AS count_appointment,
            NOW(),
            SUBSTRING_INDEX(USER(), '@', 1) AS usuario -- esto es necesario así o alcanza CURRENT_USER()?
        FROM patient AS p
        LEFT JOIN appointment AS a
        ON p.patient_id = a.patient_id
        GROUP BY p.patient_id;

        DECLARE CONTINUE HANLDER FOR NOT FOUND SET fin = 1

        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            ROLLBACK;
        END;

        START TRANSACTION;

        DELETE FROM appointments_per_patient;

        OPEN cursorb;

        loop_cursorb: LOOP
            FETCH cursorb INTO patient_id, total_appointments;
            IF fin = 1 THEN
                LEAVE loop_cursorb;
            END IF;

            INSERT INTO appointments_per_patient (patient_id, count_appointments, last_update, user)
            VALUES (patient_id, total_appointments, NOW(), SUBSTRING_INDEX(USER(), '@', 1))
        END LOOP;

        CLOSE cursorb;

END //

DELIMITER ;

CALL insert_appointments_per_patient();
SELECT *
FROM APPOINTMENTS_PER_PATIENT -- importa si es con mayúsculas o minúsculas?