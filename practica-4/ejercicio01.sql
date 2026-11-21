/* Crea un usuario para las bases de datos usando el nombre ‘appt_user’.
 * Asigne a estos todos los permisos sobre sus respectivas tablas.
 * Habiendo creado este usuario evitaremos el uso de ‘root’ para el resto del trabajo práctico.​
 * 
 * Adicionalmente, con respecto a esta base de datos:
 * 
 * a. Cree un usuario sólo con permisos para realizar consultas de selección, es decir
 * que no puedan realizar cambios en la base (ni estructural ni de datos). Use el nombre ‘appt_select’.
 * 
 * b.​ Cree un usuario que pueda realizar consultas de selección, inserción, actualización y eliminación
 * a nivel de filas, pero que no puedan modificar el esquema. Use el nombre ‘appt_update’.
 * 
 * c.​ Cree un usuario que tenga los permisos de los anteriores, pero que además
 * pueda modificar el esquema de la base de datos. Use el nombre 'appt_schema’.
*/

-- ============================================================
-- Ejercicio 1: usuarios y permisos sobre la BD appointments
-- ============================================================
-- Nota: reemplazá 'changeme' por la contraseña que quieras usar.
-- Trabajá conectado como root (o un admin) solo para este paso.
-- ============================================================

USE appointments;

-- ------------------------------------------------------------
-- Usuario principal del TP
-- Todos los permisos sobre las tablas de appointments.
-- A partir de acá, conviene usar este usuario en lugar de root.
-- ------------------------------------------------------------
CREATE USER 'appt_user'@'localhost' IDENTIFIED BY '1234';
GRANT ALL PRIVILEGES ON appointments.* TO 'appt_user'@'localhost';

-- ------------------------------------------------------------
-- a) Solo consultas (SELECT)
-- No puede cambiar datos ni estructura.
-- ------------------------------------------------------------
CREATE USER 'appt_select'@'localhost' IDENTIFIED BY '1234';
GRANT SELECT ON appointments.* TO 'appt_select'@'localhost';

-- ------------------------------------------------------------
-- b) Lectura y escritura a nivel de filas
-- SELECT / INSERT / UPDATE / DELETE
-- Sin permisos de esquema (CREATE, ALTER, DROP, etc.).
-- ------------------------------------------------------------
CREATE USER 'appt_update'@'localhost' IDENTIFIED BY '1234';
GRANT SELECT, INSERT, UPDATE, DELETE ON appointments.* TO 'appt_update'@'localhost';

-- ------------------------------------------------------------
-- c) Permisos de b) + modificar el esquema
-- ALL PRIVILEGES sobre la BD incluye DML y DDL.
-- ------------------------------------------------------------
CREATE USER 'appt_schema'@'localhost' IDENTIFIED BY '1234';
GRANT ALL PRIVILEGES ON appointments.* TO 'appt_schema'@'localhost';

-- Aplica los cambios de privilegios
FLUSH PRIVILEGES;

-- ------------------------------------------------------------
-- Verificación rápida (opcional)
-- ------------------------------------------------------------
-- SHOW GRANTS FOR 'appt_user'@'localhost';
-- SHOW GRANTS FOR 'appt_select'@'localhost';
-- SHOW GRANTS FOR 'appt_update'@'localhost';
-- SHOW GRANTS FOR 'appt_schema'@'localhost';