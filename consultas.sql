-- Consultas de la clínica. En phpMyAdmin, copie y ejecute un bloque a la vez.


-- ============ CITA CRUZADA ============
USE clinica;

SELECT id_doctor, turno INTO @doc, @hora FROM citas
 WHERE estado = 'Programada' AND fecha_hora > NOW() ORDER BY fecha_hora LIMIT 1;
SELECT 'Esta cita ya existe:' AS paso, @doc AS doctor, @hora AS hora;
-- Se intenta dar la misma hora a otro paciente. Esperado: ERROR 1062 Duplicate entry
INSERT INTO citas (id_paciente, id_doctor, fecha_hora) VALUES (1999, @doc, @hora);


-- ============ SERVIDOR Y CONEXIÓN ============
USE clinica;

SELECT VERSION() AS version, @@hostname AS servidor, @@port AS puerto;
SELECT @@datadir AS carpeta_datos, CURRENT_USER() AS usuario, CONNECTION_ID() AS conexion;
SELECT ENGINE AS motor, SUPPORT AS estado, TRANSACTIONS AS transacciones
  FROM information_schema.ENGINES WHERE ENGINE = 'InnoDB';
SHOW STATUS LIKE 'Uptime';


-- ============ ALMACENAMIENTO ============
USE clinica;

SHOW VARIABLES LIKE 'innodb_file_per_table';      -- ON: un tablespace por tabla
SHOW VARIABLES LIKE 'innodb_data_file_path';      -- tablespace del sistema (ibdata1)

-- Tablespace de cada tabla, con su datafile y tamaño en disco
SELECT NAME AS tablespace_, CONCAT(NAME, '.ibd') AS datafile,
       ROUND(FILE_SIZE / 1048576, 2) AS mb
  FROM information_schema.INNODB_SYS_TABLESPACES
 WHERE NAME LIKE 'clinica/%' ORDER BY FILE_SIZE DESC;

-- Espacio usado por datos e índices, y espacio libre dentro de cada datafile
SELECT TABLE_NAME AS tabla, TABLE_ROWS AS filas_aprox, ROUND(DATA_LENGTH / 1048576, 2) AS datos_mb,
       ROUND(INDEX_LENGTH / 1048576, 2) AS indices_mb, ROUND(DATA_FREE / 1048576, 2) AS libre_mb
  FROM information_schema.TABLES WHERE TABLE_SCHEMA = 'clinica' ORDER BY DATA_LENGTH DESC;

-- Administración: reconstruir un datafile para compactarlo
OPTIMIZE TABLE atenciones;


-- ============ MANTENIMIENTO ============
USE clinica;

SELECT estado, COUNT(*) AS total FROM citas GROUP BY estado;
CALL sp_mantenimiento();
SELECT * FROM log_mantenimiento;
SELECT estado, COUNT(*) AS total FROM citas GROUP BY estado;
SELECT EVENT_NAME AS evento, STATUS AS estado, STARTS AS proxima_ejecucion
  FROM information_schema.EVENTS WHERE EVENT_SCHEMA = 'clinica';


-- ============ PERMISOS ============
USE clinica;

-- Quitar a recepción el permiso de modificar pacientes
REVOKE UPDATE ON clinica.pacientes FROM rol_recepcion;

-- Devolverlo (ejecutar aparte, después de probar en la ventana de recepción)
-- GRANT UPDATE ON clinica.pacientes TO rol_recepcion;


-- ============ FALLA SIMULADA (antes, ejecutar respaldo.bat) ============
USE clinica;

SELECT COUNT(*) AS citas_antes FROM citas;
DROP TABLE atenciones, citas;        -- alguien borra las tablas por error
SHOW TABLES;                         -- ya no aparecen
SELECT COUNT(*) FROM citas;          -- Esperado: ERROR 1146, la tabla no existe


-- ============ DESPUÉS DE RESTAURAR ============
USE clinica;

SELECT COUNT(*) AS citas_despues FROM citas;
SELECT COUNT(*) AS atenciones_despues FROM atenciones;


-- ============ AGENDA DEL DÍA CON ÍNDICE ============
USE clinica;

DROP INDEX IF EXISTS idx_citas_fecha ON citas;
SET @dia = (SELECT DATE(MIN(fecha_hora)) FROM citas
             WHERE estado = 'Programada' AND fecha_hora >= CURDATE() + INTERVAL 1 DAY);
SET profiling = 1;

-- ANTES: type = ALL, recorre toda la tabla (columna r_rows = filas leídas)
ANALYZE SELECT id_cita, id_doctor, id_paciente, fecha_hora FROM citas
 WHERE fecha_hora >= @dia AND fecha_hora < @dia + INTERVAL 1 DAY AND estado = 'Programada';
SELECT COUNT(id_paciente) AS citas_del_dia FROM citas
 WHERE fecha_hora >= @dia AND fecha_hora < @dia + INTERVAL 1 DAY AND estado = 'Programada';

CREATE INDEX idx_citas_fecha ON citas (fecha_hora, estado);

-- DESPUÉS: type = range, lee solo las citas de ese día
ANALYZE SELECT id_cita, id_doctor, id_paciente, fecha_hora FROM citas
 WHERE fecha_hora >= @dia AND fecha_hora < @dia + INTERVAL 1 DAY AND estado = 'Programada';
SELECT COUNT(id_paciente) AS citas_del_dia FROM citas
 WHERE fecha_hora >= @dia AND fecha_hora < @dia + INTERVAL 1 DAY AND estado = 'Programada';

-- Tiempos en segundos: comparar los dos SELECT COUNT
SHOW PROFILES;

-- Monitoreo general del servidor
SHOW GLOBAL STATUS WHERE Variable_name IN ('Questions','Slow_queries','Threads_connected','Uptime');

-- Buffer Hit Ratio: porcentaje de lecturas resueltas en memoria RAM, sin ir al disco
SHOW VARIABLES LIKE 'innodb_buffer_pool_size';
SELECT ROUND(100 * (1 -
  (SELECT VARIABLE_VALUE FROM information_schema.GLOBAL_STATUS WHERE VARIABLE_NAME = 'Innodb_buffer_pool_reads') /
  (SELECT VARIABLE_VALUE FROM information_schema.GLOBAL_STATUS WHERE VARIABLE_NAME = 'Innodb_buffer_pool_read_requests')
), 2) AS buffer_hit_ratio_pct;
