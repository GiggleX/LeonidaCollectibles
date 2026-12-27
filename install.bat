@echo off
rem Leonida Collectibles: takes the pictures out of your own game and copies the mod to your mod loader.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0installer\install.ps1" %*
echo.
pause
