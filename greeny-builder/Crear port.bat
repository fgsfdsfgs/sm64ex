@echo off
rem Greeny - crea el port de Super Mario 64 para Switch con logros. Doble clic.
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0crear_port.ps1"
echo.
pause
