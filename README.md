# Base de datos para una clínica

Base de datos para administrar pacientes, doctores, citas e historias clínicas.

**Integrantes:** Eimy Isabella Diaz Jimenez, Stiven Maldonado Barragán, Jhonny Stiven Velandia

## Problema

Cuando las citas se llevan en cuadernos u hojas de cálculo, se cruzan los horarios, se repiten pacientes, cualquiera puede ver los diagnósticos y la información se puede perder. Esta base de datos lo evita con reglas, permisos y respaldos.

## Motor

MariaDB 10.4 (XAMPP), con tablas InnoDB, en el puerto 3306.

## Tablas

| Tabla | Contenido |
|---|---|
| `especialidades` | Especialidades y valor de la consulta |
| `doctores` | Doctores y su especialidad |
| `pacientes` | Datos de los pacientes |
| `citas` | Citas de cada paciente con un doctor |
| `atenciones` | Diagnóstico y tratamiento de cada cita |
| `citas_historico` | Citas canceladas antiguas |
| `log_mantenimiento` | Registro del mantenimiento automático |

## Archivos

| Archivo | Uso |
|---|---|
| `clinica_bd.sql` | Crea la base, los datos de prueba, los usuarios y el mantenimiento |
| `consultas.sql` | Consultas de demostración, separadas por tema |
| `recepcion.sql` | Prueba de permisos del usuario de recepción |
| `abrir_recepcion.bat` | Abre la consola como usuario de recepción |
| `respaldo.bat` | Crea una copia de seguridad en la carpeta `respaldos` |
| `restaurar.bat` | Restaura la copia más reciente |

## Instalación

1. Iniciar Apache y MySQL en XAMPP.
2. Abrir `http://localhost/phpmyadmin`.
3. En la pestaña **Importar**, elegir `clinica_bd.sql`. Si ya existe una base llamada `clinica`, se reemplaza.
4. En la pestaña **SQL**, ejecutar los bloques de `consultas.sql` uno por uno.

Antes del bloque **FALLA SIMULADA** se debe ejecutar `respaldo.bat`, porque ese bloque elimina tablas.

## Qué demuestra

- **Integridad:** no permite dos citas con el mismo doctor a la misma hora.
- **Almacenamiento:** un tablespace y un datafile por tabla.
- **Automatización:** un evento diario archiva citas canceladas y cierra las vencidas.
- **Seguridad:** roles con `GRANT` y `REVOKE`. Recepción no puede ver los diagnósticos.
- **Recuperación:** respaldo con `mysqldump` y restauración después de una falla.
- **Optimización:** un índice por fecha para consultar la agenda del día.

Los datos son ficticios y las contraseñas son solo para pruebas locales.
