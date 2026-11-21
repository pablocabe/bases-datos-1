/* Hallar aquellos pacientes que para todas sus consultas médicas siempre hayan
 * dejado su número de teléfono primario (nunca el teléfono secundario). */

/* NOT IN evalúa una colección completa de valores (lista),
y si alguno es NULL, se invalida toda la comparación.

NOT EXISTS evalúa cada fila individualmente,
y no se ve afectado por los NULL.

 * NOT EXISTS: no hay ninguna cita que viole la condición.
 * EXISTS: el paciente tiene al menos una cita (evita el caso vacío).
 * contact_phone NULL también se considera violación. */

SELECT p.patient_id, p.patient_name
FROM patient p
WHERE EXISTS (
	SELECT 1
	FROM appointment a2
	WHERE a2.patient_id = p.patient_id
)
AND NOT EXISTS (
	SELECT 1
	FROM appointment a
	WHERE a.patient_id = p.patient_id
	  AND (a.contact_phone IS NULL OR a.contact_phone <> p.primary_phone)
);

/* Pacientes para los cuales NO EXISTE ninguna consulta donde hayan dejado un teléfono distinto al primario */
/* Se incluyen a los pacientes sin consultas y las consultas donde no se dejaron teléfonos? */