@echo off
set "BIN=C:\xampp\mysql\bin"
rem Si root tiene clave, escriba:  set "CLAVE=-pSuClave"
set "CLAVE="
chcp 65001 >nul
cd /d "%~dp0"
if not exist respaldos mkdir respaldos
for /f %%i in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "FECHA=%%i"
set "ARCHIVO=respaldos\clinica_%FECHA%.sql"
"%BIN%\mysqldump.exe" -u root %CLAVE% --single-transaction --routines --events --triggers --default-character-set=utf8mb4 --result-file="%ARCHIVO%" clinica
if errorlevel 1 (
  echo ERROR: el respaldo fallo. NO simule la falla todavia.
  if not "%~1"=="auto" pause
  exit /b 1
)
echo Respaldo creado: %ARCHIVO%
dir respaldos
if not "%~1"=="auto" pause
