# Guía TP4 — Del punto 6 en adelante

Resumen práctico de lo que necesitás para resolver **stored procedures, cursores, transacciones, triggers y EXPLAIN** en la Práctica 4 (BD1 2026), cruzando teoría (clases 06/07), explicación de práctica y enunciado.

---

## 0. Contexto del esquema

Tablas normalizadas (las usás con estos nombres en MySQL):

| Tabla | Clave / idea |
|-------|----------------|
| `patient` | `patient_id` |
| `doctor` | `doctor_id` |
| `appointment` | `(patient_id, appointment_date)` |
| `medical_review` | `(patient_id, appointment_date, doctor_id)` |
| `prescribed_medication` | `(patient_id, appointment_date, medication_name)` |

Tabla del **ejercicio 5** (base de los puntos 6 y 8):

```sql
CREATE TABLE APPOINTMENTS_PER_PATIENT (
    idApP INT(11) AUTO_INCREMENT,
    patient_id INT(11),
    count_appointments INT(11),
    last_update DATETIME,
    user VARCHAR(16),
    PRIMARY KEY (idApP)
);
```

Notas rápidas:

- `INT` e `INTEGER` son lo mismo.
- `user` es palabra reservada: conviene escribirla como `` `user` `` en SQL.
- Mayúsculas/minúsculas de nombres de tabla: en Linux MySQL suele ser case-sensitive según el FS; usá el nombre exacto con el que la creaste.

---

## 1. Piezas que se repiten en casi todos los ejercicios

### 1.1 `DELIMITER`

Dentro de un SP/trigger hay muchos `;`. Hay que cambiar el delimitador para que MySQL no corte el bloque a la mitad:

```sql
DELIMITER //

CREATE PROCEDURE ejemplo()
BEGIN
    -- sentencias con ;
END //

DELIMITER ;
```

### 1.2 Fecha y usuario actuales

| Necesidad | Función / expresión |
|-----------|---------------------|
| Fecha/hora actual | `NOW()` |
| Usuario de la sesión (`usuario@host`) | `USER()` o `CURRENT_USER()` |
| Solo el nombre, sin host | `SUBSTRING_INDEX(USER(), '@', 1)` |

El enunciado pide **solo el nombre de usuario, sin el host** → usá `SUBSTRING_INDEX`.

### 1.3 Transacciones (ACID)

```sql
START TRANSACTION;
    -- varias sentencias
COMMIT;      -- confirma todo
-- o
ROLLBACK;    -- deshace todo
```

Propiedades:

- **Atomicidad**: todo o nada
- **Consistencia**: la BD queda válida
- **Aislamiento**: no se mezclan resultados de transacciones concurrentes
- **Durabilidad**: lo commiteado queda permanente

Motor: necesitás **InnoDB** (el default actual). MyISAM no soporta transacciones.

---

## 2. Stored Procedures

### ¿Qué son?

Bloque de SQL **guardado en el servidor**, precompilado, invocable con `CALL`. Sirven para:

- encapsular lógica compleja
- operar fila a fila (con cursores)
- agrupar varias escrituras en una transacción
- reducir tráfico cliente–servidor y homogeneizar acceso

### Privilegio

| Acción | Privilegio |
|--------|------------|
| Crear | `CREATE ROUTINE` |
| Modificar | `ALTER ROUTINE` |
| Ejecutar | `EXECUTE` |

### Estructura general

```sql
DELIMITER //

CREATE PROCEDURE nombre_proc (
    IN  p_entrada INT,
    OUT p_salida  INT
)
BEGIN
    DECLARE v_local INT DEFAULT 0;

    -- SQL, IF, LOOP, cursores, transacciones, etc.

END //

DELIMITER ;

CALL nombre_proc(123, @resultado);
SELECT @resultado;
```

### Parámetros

| Tipo | Significado |
|------|-------------|
| `IN` | Entrada. Se puede modificar adentro; **no** se refleja afuera. |
| `OUT` | Salida. Se asigna adentro y **sí** se refleja afuera. |
| `INOUT` | Entrada y salida; los cambios se reflejan afuera. |

Todo parámetro actúa como variable local dentro del SP.

### Variables locales

```sql
DECLARE precio_minimo DECIMAL(5,2) DEFAULT 100.00;
```

**Orden obligatorio dentro del `BEGIN`:**

1. `DECLARE` de variables
2. `DECLARE` de condiciones / handlers
3. `DECLARE` de cursores
4. resto del código

### Control de flujo (útil)

```sql
IF condicion THEN
    ...
ELSEIF otra THEN
    ...
ELSE
    ...
END IF;

WHILE condicion DO
    ...
END WHILE;

-- LOOP clásico (muy usado con cursores)
nombre_loop: LOOP
    ...
    IF condicion THEN
        LEAVE nombre_loop;
    END IF;
END LOOP;
```

### Ejemplo de la explicación de práctica (conteo)

```sql
DELIMITER //
CREATE PROCEDURE obtener_cantidad_de_citas (
    IN  p_patient_id INT,
    OUT p_appointment_count INT
)
BEGIN
    SELECT COUNT(*)
    INTO p_appointment_count
    FROM appointment
    WHERE patient_id = p_patient_id;
END //
DELIMITER ;

CALL obtener_cantidad_de_citas(1, @cant);
SELECT @cant;
```

### Ejemplo con transacción (explicación de práctica)

```sql
DELIMITER //
CREATE PROCEDURE registrar_revision (
    IN p_patient_id INT,
    IN p_doctor_id INT,
    IN p_appointment_date DATE,
    IN p_medication_name VARCHAR(100)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
        ROLLBACK;

    START TRANSACTION;

    INSERT INTO medical_review (patient_id, appointment_date, doctor_id)
    VALUES (p_patient_id, p_appointment_date, p_doctor_id);

    INSERT INTO prescribed_medication (patient_id, appointment_date, medication_name)
    VALUES (p_patient_id, p_appointment_date, p_medication_name);

    COMMIT;
END //
DELIMITER ;
```

---

## 3. Excepciones / handlers

Una excepción interrumpe el flujo normal. En un SP se maneja con:

```sql
DECLARE CONTINUE HANDLER FOR NOT FOUND SET fin = 1;
DECLARE EXIT HANDLER FOR SQLEXCEPTION ROLLBACK;
```

| Acción | Efecto |
|--------|--------|
| `CONTINUE` | Sigue ejecutando el SP |
| `EXIT` | Termina el SP |

Condiciones frecuentes:

| Condición | Significado |
|-----------|-------------|
| `NOT FOUND` | SQLSTATE `02…` — **clave con cursores** (cuando `FETCH` no tiene más filas) |
| `SQLWARNING` | SQLSTATE `01…` |
| `SQLEXCEPTION` | Cualquier otro error “serio” |

Si no hay handler:

- `SQLEXCEPTION` → actúa como `EXIT`
- `SQLWARNING` → actúa como `CONTINUE`
- `NOT FOUND` normal → `CONTINUE` (pero conviene manejarlo igual)

---

## 4. Cursores (núcleo del ejercicio 6)

### ¿Qué son?

Estructura que guarda el resultado de un `SELECT` para recorrerlo **tupla a tupla** dentro de un SP.

### Ciclo de vida (siempre igual)

1. `DECLARE` cursor
2. `OPEN`
3. `FETCH` (en un loop)
4. `CLOSE`

```sql
DECLARE done INT DEFAULT 0;
DECLARE v_patient_id INT;
DECLARE v_count INT;

DECLARE cur CURSOR FOR
    SELECT patient_id, COUNT(*)
    FROM appointment
    GROUP BY patient_id;

DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;

OPEN cur;

read_loop: LOOP
    FETCH cur INTO v_patient_id, v_count;
    IF done = 1 THEN
        LEAVE read_loop;
    END IF;

    -- usar v_patient_id, v_count (INSERT, etc.)
END LOOP;

CLOSE cur;
```

Reglas importantes:

- El `HANDLER FOR NOT FOUND` debe declararse **después** del cursor (o al menos antes del `OPEN`/`FETCH`).
- Cantidad y orden de variables en `FETCH … INTO` = cantidad y orden de columnas del `SELECT` del cursor.
- En el ej. 6, `NOW()` y el usuario **no hace falta** meterlos en el cursor: podés calcularlos al insertar.

---

## 5. Triggers

### ¿Qué son?

Objeto asociado a **una tabla** que se dispara ante un evento (`INSERT` / `UPDATE` / `DELETE`), en un momento (`BEFORE` / `AFTER`).

```sql
DELIMITER //
CREATE TRIGGER nombre_trigger
{BEFORE | AFTER} {INSERT | UPDATE | DELETE}
ON nombre_tabla
FOR EACH ROW
BEGIN
    -- cuerpo
END //
DELIMITER ;
```

- `FOR EACH ROW`: se ejecuta **una vez por cada fila** afectada.
- No puede haber dos triggers en la misma tabla con el **mismo momento + misma sentencia**.
- Privilegio: `TRIGGER`.

### `OLD` y `NEW`

| Operación | Disponible |
|-----------|------------|
| `INSERT` | solo `NEW` |
| `UPDATE` | `OLD` y `NEW` |
| `DELETE` | solo `OLD` |

```sql
-- Ejemplo explicación TP4: contact_phone por defecto
DELIMITER //
CREATE TRIGGER trg_set_contact_phone
BEFORE INSERT ON appointment
FOR EACH ROW
BEGIN
    IF NEW.contact_phone IS NULL THEN
        SET NEW.contact_phone = (
            SELECT primary_phone
            FROM patient
            WHERE patient_id = NEW.patient_id
        );
    END IF;
END //
DELIMITER ;
```

### Limitaciones (teoría clase 07)

- Preferí `OLD`/`NEW` para la fila afectada.
- Tradicionalmente: no `CALL` a procedures desde el trigger; no `START TRANSACTION` / `COMMIT` / `ROLLBACK` dentro del trigger.
- No se asocia un trigger a una **vista**.

### Ejercicio 7 — Verdadero / Falso (con justificación)

| # | Afirmación | Respuesta |
|---|------------|-----------|
| **a** | Un trigger se ejecuta únicamente cuando se inserta una fila. | **Falso**. También con `UPDATE` y `DELETE`. |
| **b** | BEFORE/AFTER se define automáticamente según el tipo de operación. | **Falso**. Lo elegís vos al crear el trigger (`BEFORE` o `AFTER`). |
| **c** | Todo trigger debe asociarse a una tabla en concreto. | **Verdadero**. |
| **d** | `NEW` y `OLD` se pueden usar ambos independientemente de la operación. | **Falso**. En `INSERT` no hay `OLD`; en `DELETE` no hay `NEW`. |
| **e** | `FOR EACH ROW` indica que se ejecuta una vez por cada fila afectada. | **Verdadero**. |

---

## 6. Cómo resolver cada ejercicio (6 → 11)

### Ejercicio 6 — SP + transacción + cursor → `APPOINTMENTS_PER_PATIENT`

**Qué pide**

1. Contar appointments por `patient_id`
2. Meter ese resultado en un **cursor**
3. Iterar e **INSERT** en `APPOINTMENTS_PER_PATIENT`
4. Todo dentro de una **transacción**
5. `last_update = NOW()`, `` `user` `` = nombre sin host

**Plantilla completa**

```sql
DELIMITER //

CREATE PROCEDURE insert_appointments_per_patient()
BEGIN
    DECLARE v_patient_id INT;
    DECLARE v_count INT;
    DECLARE done INT DEFAULT 0;

    DECLARE cur CURSOR FOR
        SELECT p.patient_id, COUNT(a.appointment_date)
        FROM patient p
        LEFT JOIN appointment a ON p.patient_id = a.patient_id
        GROUP BY p.patient_id;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
    END;

    START TRANSACTION;

    OPEN cur;

    read_loop: LOOP
        FETCH cur INTO v_patient_id, v_count;
        IF done = 1 THEN
            LEAVE read_loop;
        END IF;

        INSERT INTO APPOINTMENTS_PER_PATIENT (
            patient_id, count_appointments, last_update, `user`
        ) VALUES (
            v_patient_id,
            v_count,
            NOW(),
            SUBSTRING_INDEX(USER(), '@', 1)
        );
    END LOOP;

    CLOSE cur;
    COMMIT;
END //

DELIMITER ;

CALL insert_appointments_per_patient();
SELECT * FROM APPOINTMENTS_PER_PATIENT;
```

Tips:

- `LEFT JOIN` + `COUNT(a.appointment_date)` incluye pacientes con 0 turnos (`COUNT` de NULL = 0). Si solo querés pacientes con al menos un turno, usá `INNER JOIN` / `FROM appointment … GROUP BY`.
- `idApP` es `AUTO_INCREMENT`: no lo inserts.
- Si corrés el SP dos veces, se duplican filas (el enunciado no pide truncate/upsert).

---

### Ejercicio 8 — Trigger al insertar en `appointment`

**Qué pide:** al insertar en `appointment`, actualizar en `APPOINTMENTS_PER_PATIENT`:

- `count_appointments` (sumar 1)
- `last_update = NOW()`
- `` `user` `` = usuario sin host

**Idea típica (AFTER INSERT):**

```sql
DELIMITER //

CREATE TRIGGER trg_after_insert_appointment
AFTER INSERT ON appointment
FOR EACH ROW
BEGIN
    -- Si ya existe fila del paciente: actualizar
    IF EXISTS (
        SELECT 1 FROM APPOINTMENTS_PER_PATIENT
        WHERE patient_id = NEW.patient_id
    ) THEN
        UPDATE APPOINTMENTS_PER_PATIENT
        SET count_appointments = count_appointments + 1,
            last_update = NOW(),
            `user` = SUBSTRING_INDEX(USER(), '@', 1)
        WHERE patient_id = NEW.patient_id;
    ELSE
        -- Si no existe (nunca corrió el SP del 6): insertar
        INSERT INTO APPOINTMENTS_PER_PATIENT (
            patient_id, count_appointments, last_update, `user`
        ) VALUES (
            NEW.patient_id, 1, NOW(), SUBSTRING_INDEX(USER(), '@', 1)
        );
    END IF;
END //

DELIMITER ;
```

Usá `NEW.patient_id` (es un `INSERT`). Momento: `AFTER` suele ser más natural porque el appointment ya quedó insertado.

---

### Ejercicio 9 — SP que agrega appointment + medical_review + prescribed_medication

**Parámetros:**  
`patient_id`, `doctor_id`, `appointment_duration`, `contact_phone`, `medication_name`

**Fijos / derivados:**

- `appointment_date` = fecha actual (`NOW()` o `CURDATE()`; coherente en las 3 tablas)
- resto de atributos de appointment → `NULL` (`observations`, `payment_card`)

**Plantilla:**

```sql
DELIMITER //

CREATE PROCEDURE add_appointment_full (
    IN p_patient_id INT,
    IN p_doctor_id INT,
    IN p_appointment_duration INT,
    IN p_contact_phone VARCHAR(45),
    IN p_medication_name VARCHAR(30)
)
BEGIN
    DECLARE v_date DATETIME;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
    END;

    SET v_date = NOW();

    START TRANSACTION;

    INSERT INTO appointment (
        patient_id, appointment_date, appointment_duration,
        contact_phone, observations, payment_card
    ) VALUES (
        p_patient_id, v_date, p_appointment_duration,
        p_contact_phone, NULL, NULL
    );

    INSERT INTO medical_review (patient_id, appointment_date, doctor_id)
    VALUES (p_patient_id, v_date, p_doctor_id);

    INSERT INTO prescribed_medication (patient_id, appointment_date, medication_name)
    VALUES (p_patient_id, v_date, p_medication_name);

    COMMIT;
END //

DELIMITER ;
```

Importante: **la misma** `v_date` en las tres inserciones (FK de `medical_review` y `prescribed_medication` apuntan a `appointment`).

Si tenés el trigger del ej. 8, al insertar el appointment se actualizará solo `APPOINTMENTS_PER_PATIENT`.

---

### Ejercicio 10 — Ejecutar el SP del 9

```sql
CALL add_appointment_full(
    10004427,
    1003,
    30,
    '+54 15 2913 9963',
    'Paracetamol'
);
```

Verificá:

```sql
SELECT * FROM appointment
WHERE patient_id = 10004427
ORDER BY appointment_date DESC LIMIT 1;

SELECT * FROM medical_review
WHERE patient_id = 10004427
ORDER BY appointment_date DESC LIMIT 5;

SELECT * FROM prescribed_medication
WHERE patient_id = 10004427
ORDER BY appointment_date DESC LIMIT 5;

SELECT * FROM APPOINTMENTS_PER_PATIENT
WHERE patient_id = 10004427;
```

---

### Ejercicio 11 — `EXPLAIN` y optimización

Consulta:

```sql
SELECT COUNT(a.patient_id)
FROM appointment a, patient p, doctor d, medical_review mr
WHERE a.patient_id = p.patient_id
  AND a.patient_id = mr.patient_id
  AND a.appointment_date = mr.appointment_date
  AND mr.doctor_id = d.doctor_id
  AND d.doctor_speciality = 'Cardiology'   -- en el dump puede ser doctor_specialty
  AND p.patient_city = 'Rosario';
```

Analizar:

```sql
EXPLAIN
SELECT COUNT(a.patient_id)
...;
```

#### a) Columnas relevantes del plan

| Columna | Para qué sirve |
|---------|----------------|
| `type` | Cómo se accede / cómo es el join (mejor → peor) |
| `possible_keys` | Índices candidatos |
| `key` | Índice efectivamente elegido |
| `rows` | Filas estimadas a examinar |
| `filtered` | % de filas que pasan el filtro |
| `Extra` | `Using where`, `Using filesort`, `Using temporary`, etc. |

Producto de los `rows` ≈ cuánto trabajo hace MySQL.

#### b) Valores de `type` (de mejor a peor, resumen)

| type | Idea |
|------|------|
| `system` / `const` | 0–1 fila, muy rápido |
| `eq_ref` | 1 fila por combinación vía PK/UNIQUE (mejor join) |
| `ref` | varias filas vía índice no único / parcial |
| `range` | rango sobre índice |
| `index` | escaneo completo del índice |
| `ALL` | **full table scan** (malo en tablas grandes) |

#### c) Mejoras típicas

Crear índices sobre columnas filtradas y de join, por ejemplo:

```sql
CREATE INDEX idx_patient_city ON patient (patient_city);
CREATE INDEX idx_doctor_speciality ON doctor (doctor_speciality);
-- medical_review.doctor_id ya suele tener índice por FK; si no:
CREATE INDEX idx_mr_doctor ON medical_review (doctor_id);
```

También: reescribir el producto cartesiano con `INNER JOIN` explícito (legibilidad; el optimizador suele tratarlo igual).

Si un índice “debería” usarse y no se usa:

```sql
ANALYZE TABLE patient, doctor, appointment, medical_review;
```

#### d) Volver a correr `EXPLAIN` y comparar

Buscá: menos `ALL`, aparición de `ref`/`eq_ref`, menos `rows`, `key` no nulo.

---

## 7. Funciones vs Stored Procedures (clase 07)

| | **Function** | **Stored Procedure** |
|--|--------------|----------------------|
| Retorno | Un solo valor | Puede no devolver nada / varios OUT / result sets |
| Parámetros | Solo `IN` | `IN`, `OUT`, `INOUT` |
| Modificar datos | No (en el modelo de la cátedra) | Sí |
| Uso en `SELECT` | Sí | No (`CALL`) |

`LAST_INSERT_ID()`: último valor de columna `AUTO_INCREMENT` de la sesión.

---

## 8. Checklist mental antes de entregar

- [ ] `DELIMITER //` … `DELIMITER ;` alrededor de SP y triggers
- [ ] Ej. 6: `START TRANSACTION` + cursor (`DECLARE`/`OPEN`/`FETCH`/`CLOSE`) + `COMMIT`
- [ ] Handler `NOT FOUND` para salir del loop del cursor
- [ ] `SUBSTRING_INDEX(USER(), '@', 1)` para el campo `user`
- [ ] `` `user` `` entre backticks
- [ ] Ej. 7: V/F justificados (a F, b F, c V, d F, e V)
- [ ] Ej. 8: trigger `AFTER INSERT ON appointment` actualizando `APPOINTMENTS_PER_PATIENT` con `NEW.patient_id`
- [ ] Ej. 9: una sola fecha (`NOW()`) compartida en appointment + medical_review + prescribed_medication + transacción
- [ ] Ej. 10: `CALL` con los 5 valores dados
- [ ] Ej. 11: `EXPLAIN`, comentar `type`/`rows`/`key`, proponer índices, volver a explicar

---

## 9. Referencias rápidas del material

- Clase 06: DDL/DCL/DML, vistas, introducción a stored procedures
- Clase 07: funciones, excepciones, **cursores**, **transacciones**, **triggers**, índices, **EXPLAIN**, seguridad
- Explicación práctica TP4: vistas, triggers (`OLD`/`NEW`), SP con parámetros y transacciones
- Enunciado TP4: puntos 5–11 (tabla auxiliar + SP + V/F triggers + trigger + SP compuesto + CALL + EXPLAIN)

Documentación MySQL: https://dev.mysql.com/doc/refman/9.7/en/
