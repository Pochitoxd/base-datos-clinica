SELECT CURRENT_USER() AS usuario, CURRENT_ROLE() AS rol;
-- Funciona: ver pacientes
SELECT * FROM clinica.pacientes LIMIT 3;
-- Funciona, salvo que le hayan quitado el permiso: cambiar un teléfono
UPDATE clinica.pacientes SET telefono = '3001112233' WHERE id_paciente = 1;
-- Esperado: ERROR 1142, no puede ver diagnósticos
SELECT * FROM clinica.atenciones LIMIT 3;
-- Esperado: ERROR 1142, no puede borrar citas
DELETE FROM clinica.citas WHERE id_cita = 1;
