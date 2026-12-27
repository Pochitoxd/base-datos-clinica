@echo off
set "BIN=C:\xampp\mysql\bin"
rem Si root tiene clave, escriba:  set "CLAVE=-pSuClave"
set "CLAVE="
chcp 65001 >nul
cd /d "%~dp0"
title RECEPCION
"%BIN%\mysql.exe" -u recepcion1 -pRecepcion#2026 --default-character-set=utf8mb4 --prompt="RECEPCION> "
pause
