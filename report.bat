@echo off
rem Leonida Collectibles: puts your save, vise.log and the mod's own file into one zip for a bug report. Sends nothing.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0installer\report.ps1" %*
echo.
pause
