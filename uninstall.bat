@echo off
rem Leonida Collectibles: takes the mod out again. Your ticks stay.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0installer\install.ps1" -Uninstall %*
echo.
pause
