@echo off
set "BIN=C:\xampp\mysql\bin"
rem Si root tiene clave, escriba:  set "CLAVE=-pSuClave"
set "CLAVE="
chcp 65001 >nul
cd /d "%~dp0"
set "ULTIMO="
for /f "delims=" %%i in ('dir /b /o:n respaldos\clinica_*.sql') do set "ULTIMO=%%i"
if "%ULTIMO%"=="" (
  echo No hay respaldos.
  pause
  exit /b 1
)
echo Restaurando respaldos\%ULTIMO% ...
"%BIN%\mysql.exe" -u root %CLAVE% --default-character-set=utf8mb4 clinica < "respaldos\%ULTIMO%"
if errorlevel 1 (
  echo ERROR: la restauracion fallo.
  pause
  exit /b 1
)
echo Base de datos restaurada.
pause
