@echo off
title Dompet Saku - Publish ke GitHub
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tool\publish.ps1"
echo.
pause
