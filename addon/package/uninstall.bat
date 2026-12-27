@echo off
rem Leonida Collectibles, optional add-on: takes that file out again.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0files\install.ps1" -Uninstall %*
echo.
pause
