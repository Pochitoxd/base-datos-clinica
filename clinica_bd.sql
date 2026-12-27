-- Base de datos de la clínica
-- Si ya existe la base "clinica", la borra y la crea de nuevo.

DROP DATABASE IF EXISTS clinica;
CREATE DATABASE clinica CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- Cada tabla InnoDB queda en su propio tablespace, con su propio datafile (.ibd)
SET GLOBAL innodb_file_per_table = ON;

USE clinica;

CREATE TABLE especialidades (
  id_especialidad INT AUTO_INCREMENT PRIMARY KEY,
  nombre          VARCHAR(60) NOT NULL UNIQUE,
  valor_consulta  DECIMAL(10,2) NOT NULL DEFAULT 50000.00 CHECK (valor_consulta > 0)
) ENGINE = InnoDB;

CREATE TABLE doctores (
  id_doctor       INT AUTO_INCREMENT PRIMARY KEY,
  nombre          VARCHAR(100) NOT NULL,
  registro_medico VARCHAR(20)  NOT NULL UNIQUE,
  id_especialidad INT NOT NULL,
  CONSTRAINT fk_doctor_especialidad FOREIGN KEY (id_especialidad) REFERENCES especialidades(id_especialidad)
) ENGINE = InnoDB;

CREATE TABLE pacientes (
  id_paciente      INT AUTO_INCREMENT PRIMARY KEY,
  documento        VARCHAR(20)  NOT NULL UNIQUE,   -- evita pacientes duplicados
  nombre           VARCHAR(100) NOT NULL,
  fecha_nacimiento DATE NOT NULL,
  telefono         VARCHAR(20)
) ENGINE = InnoDB;

CREATE TABLE citas (
  id_cita     INT AUTO_INCREMENT PRIMARY KEY,
  id_paciente INT NOT NULL,
  id_doctor   INT NOT NULL,
  fecha_hora  DATETIME NOT NULL,
  estado      ENUM('Programada','Atendida','Cancelada','No asistió') NOT NULL DEFAULT 'Programada',
  -- Si la cita se cancela, el turno queda NULL y el horario se libera
  turno       DATETIME GENERATED ALWAYS AS (IF(estado = 'Cancelada', NULL, fecha_hora)) STORED,
  UNIQUE KEY uq_doctor_turno (id_doctor, turno),   -- un doctor no puede tener dos citas a la misma hora
  KEY idx_paciente (id_paciente),
  CONSTRAINT chk_horario CHECK (HOUR(fecha_hora) BETWEEN 7 AND 18),   -- horario de atención
  CONSTRAINT fk_cita_paciente FOREIGN KEY (id_paciente) REFERENCES pacientes(id_paciente),
  CONSTRAINT fk_cita_doctor   FOREIGN KEY (id_doctor)   REFERENCES doctores(id_doctor)
) ENGINE = InnoDB;

CREATE TABLE atenciones (                          -- historia clínica (dato sensible)
  id_atencion INT AUTO_INCREMENT PRIMARY KEY,
  id_cita     INT NOT NULL UNIQUE,
  diagnostico VARCHAR(200) NOT NULL,
  tratamiento VARCHAR(200),
  CONSTRAINT fk_atencion_cita FOREIGN KEY (id_cita) REFERENCES citas(id_cita)
) ENGINE = InnoDB;

CREATE TABLE citas_historico (                     -- citas canceladas antiguas
  id_cita       INT PRIMARY KEY,
  id_paciente   INT NOT NULL,
  id_doctor     INT NOT NULL,
  fecha_hora    DATETIME NOT NULL,
  archivada_el  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE = InnoDB;

CREATE TABLE log_mantenimiento (
  id_log       INT AUTO_INCREMENT PRIMARY KEY,
  ejecutado_el DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  archivadas   INT NOT NULL,
  no_asistio   INT NOT NULL,
  resultado    VARCHAR(200) NOT NULL
) ENGINE = InnoDB;


-- Datos de prueba (ficticios)
SET SESSION max_recursive_iterations = 10000;

INSERT INTO especialidades (nombre, valor_consulta) VALUES
 ('Medicina general', 50000),('Pediatría', 70000),('Cardiología', 120000),
 ('Dermatología', 90000),('Ginecología', 90000);

INSERT INTO doctores (nombre, registro_medico, id_especialidad) VALUES
 ('Laura Gómez','RM-1001',1),('Andrés Rojas','RM-1002',1),('Camila Torres','RM-1003',2),
 ('Felipe Díaz','RM-1004',2),('Marta Ruiz','RM-1005',3),('Jorge Peña','RM-1006',3),
 ('Diana Castro','RM-1007',4),('Luis Herrera','RM-1008',4),('Paula Vargas','RM-1009',5),
 ('Iván Moreno','RM-1010',5);

-- 2.000 pacientes
INSERT INTO pacientes (documento, nombre, fecha_nacimiento, telefono)
WITH RECURSIVE n AS (SELECT 1 AS i UNION ALL SELECT i + 1 FROM n WHERE i < 2000)
SELECT CONCAT('DOC', LPAD(i, 6, '0')),
       CONCAT(ELT(1 + i % 10,'Ana','Carlos','Sofía','Miguel','Valentina','Juan','Daniela','Pedro','Lucía','Mateo'),' ',
              ELT(1 + (i DIV 10) % 10,'García','Martínez','López','Rodríguez','Pérez','Sánchez','Ramírez','Flores','Ortiz','Suárez')),
       DATE_SUB('2015-01-01', INTERVAL (i * 13) % 25000 DAY),
       CONCAT('300000', LPAD(i, 4, '0'))
FROM n;

-- Citas de los últimos 365 días y los próximos 15: 10 doctores, 16 turnos de 30 min, sin domingos
INSERT INTO citas (id_paciente, id_doctor, fecha_hora, estado)
WITH RECURSIVE d AS (SELECT -365 AS dia UNION ALL SELECT dia + 1 FROM d WHERE dia < 15),
               t AS (SELECT 0 AS turno UNION ALL SELECT turno + 1 FROM t WHERE turno < 15)
SELECT 1 + ((dia + 365) * 160 + turno * 10 + doc.id_doctor) % 2000,
       doc.id_doctor,
       TIMESTAMP(CURDATE() + INTERVAL dia DAY, '08:00:00') + INTERVAL turno * 30 MINUTE,
       CASE WHEN (dia + 400 + turno * 3 + doc.id_doctor) % 10 = 0 THEN 'Cancelada'
            WHEN dia >= 0 THEN 'Programada'
            WHEN (dia + 400 + turno * 3 + doc.id_doctor) % 17 = 0 THEN 'Programada'  -- vencidas sin cerrar
            ELSE 'Atendida' END
FROM d CROSS JOIN t CROSS JOIN doctores doc
WHERE DAYOFWEEK(CURDATE() + INTERVAL dia DAY) <> 1;

INSERT INTO atenciones (id_cita, diagnostico, tratamiento)
SELECT id_cita,
       ELT(1 + id_cita % 4,'Control general','Infección respiratoria','Hipertensión','Dermatitis'),
       ELT(1 + id_cita % 4,'Ninguno','Reposo e hidratación','Control mensual','Crema tópica')
FROM citas WHERE estado = 'Atendida';

ANALYZE TABLE pacientes, citas, atenciones;
SELECT (SELECT COUNT(*) FROM pacientes) AS pacientes, (SELECT COUNT(*) FROM doctores) AS doctores,
       (SELECT COUNT(*) FROM citas) AS citas, (SELECT COUNT(*) FROM atenciones) AS atenciones;


-- Usuarios y permisos
CREATE ROLE IF NOT EXISTS rol_recepcion;
CREATE ROLE IF NOT EXISTS rol_doctor;

-- Recepción maneja pacientes y citas, pero NO ve la historia clínica
GRANT SELECT, INSERT, UPDATE ON clinica.pacientes TO rol_recepcion;
GRANT SELECT, INSERT, UPDATE ON clinica.citas     TO rol_recepcion;
GRANT SELECT ON clinica.doctores       TO rol_recepcion;
GRANT SELECT ON clinica.especialidades TO rol_recepcion;

-- El doctor consulta la agenda y registra la atención
GRANT SELECT ON clinica.pacientes TO rol_doctor;
GRANT SELECT ON clinica.citas     TO rol_doctor;
GRANT SELECT, INSERT, UPDATE ON clinica.atenciones TO rol_doctor;

CREATE USER IF NOT EXISTS 'recepcion1'@'localhost' IDENTIFIED BY 'Recepcion#2026';
CREATE USER IF NOT EXISTS 'doctor1'@'localhost'    IDENTIFIED BY 'Doctor#2026';
GRANT rol_recepcion TO 'recepcion1'@'localhost';
GRANT rol_doctor    TO 'doctor1'@'localhost';
SET DEFAULT ROLE rol_recepcion FOR 'recepcion1'@'localhost';
SET DEFAULT ROLE rol_doctor    FOR 'doctor1'@'localhost';


-- Mantenimiento automático
DROP PROCEDURE IF EXISTS sp_mantenimiento;
DELIMITER $$
CREATE PROCEDURE sp_mantenimiento()
BEGIN
  DECLARE v_archivadas, v_no_asistio INT DEFAULT 0;
  DECLARE v_limite DATETIME DEFAULT CURDATE() - INTERVAL 90 DAY;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    GET DIAGNOSTICS CONDITION 1 @msg = MESSAGE_TEXT;
    ROLLBACK;                                      -- o se hace todo, o no se hace nada
    INSERT INTO log_mantenimiento (archivadas, no_asistio, resultado)
    VALUES (0, 0, LEFT(CONCAT('ERROR: ', @msg), 200));
  END;

  START TRANSACTION;
    -- 1) Archivar las citas canceladas con más de 90 días
    INSERT INTO citas_historico (id_cita, id_paciente, id_doctor, fecha_hora)
      SELECT id_cita, id_paciente, id_doctor, fecha_hora
        FROM citas WHERE estado = 'Cancelada' AND fecha_hora < v_limite;
    SET v_archivadas = ROW_COUNT();
    DELETE FROM citas WHERE estado = 'Cancelada' AND fecha_hora < v_limite;

    -- 2) Cerrar las citas vencidas que nadie atendió
    UPDATE citas SET estado = 'No asistió' WHERE estado = 'Programada' AND fecha_hora < CURDATE();
    SET v_no_asistio = ROW_COUNT();

    INSERT INTO log_mantenimiento (archivadas, no_asistio, resultado)
    VALUES (v_archivadas, v_no_asistio, 'OK');
  COMMIT;
END$$
DELIMITER ;

-- Programarlo todos los días a las 2:00 a. m.
SET GLOBAL event_scheduler = ON;   -- para dejarlo fijo: event_scheduler=ON bajo [mysqld] en my.ini
DROP EVENT IF EXISTS ev_mantenimiento_diario;
CREATE EVENT ev_mantenimiento_diario
  ON SCHEDULE EVERY 1 DAY STARTS TIMESTAMP(CURDATE() + INTERVAL 1 DAY, '02:00:00')
  DO CALL clinica.sp_mantenimiento();
