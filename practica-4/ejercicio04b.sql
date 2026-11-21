/*  Utiliza la vista generada en el ejercicio anterior para resolver las siguientes consultas:
b.​ Obtener los nombres de los pacientes sin doctores en su ciudad */

SELECT p.patient_name
FROM patient AS p
LEFT JOIN doctors_per_patients AS dp
ON p.patient_id = dp.patient_id
WHERE dp.doctor_id is NULL;

/* Otra forma, consultar si es válida porque también
utiliza la vista generada pero de otra forma */

SELECT p.patient_name
FROM patient AS p
WHERE NOT EXISTS (
    SELECT 1
    FROM doctors_per_patients AS dp
    WHERE dp.patient_id = p.patient_id
);

/* Otra forma */

SELECT patient_name
FROM patient
WHERE patient_id NOT IN (
    SELECT patient_id
    FROM doctors_per_patients
);