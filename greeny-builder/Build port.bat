@echo off
rem Greeny - builds a Switch port with achievements. Double-click to run.
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0build_port.ps1"
echo.
pause
