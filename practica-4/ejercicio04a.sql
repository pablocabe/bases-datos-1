/* Utiliza la vista generada en el ejercicio anterior para resolver las siguientes consultas:
a.​ Obtener la cantidad de doctores por cada paciente que tiene disponible en su ciudad */

SELECT patient_id, COUNT(doctor_id) AS cant_doctores
FROM doctors_per_patients
GROUP BY patient_id;

/* Regla: lo que no va dentro de COUNT/SUM/etc. tiene que estar en el GROUP BY. Acá es patient_id */