/* Escribe y ejecute la sentencia correspondiente para crear la siguiente tabla:
APPOINTMENTS_PER_PATIENT​
idApP: int(11) PK AI​
patient_id: int(11) ​
count_appointments: int(11) ​
last_update: datetime ​
user: varchar(16) */

CREATE TABLE APPOINTMENTS_PER_PATIENT (
    idApP integer(11) auto_increment,
    patient_id integer(11),
    count_appointments integer(11),
    last_update datetime,
    user varchar(16), -- lleva comillas?
    primary key (idApP)
);

/* Consultar si PK se declara al principio o al final
y si INT es lo mismo que integer */

/* Las , y ; se corrigen en el parcial? */
