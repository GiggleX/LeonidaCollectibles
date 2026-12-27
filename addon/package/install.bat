@echo off
rem Leonida Collectibles, optional add-on: copies one file into the plugins folder of your mod loader.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0files\install.ps1" %*
echo.
pause
