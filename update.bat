@echo off
rem Leonida Collectibles: looks for a newer version on GitHub and installs it. Your ticks and settings stay.
rem In brackets, because an update also renews this file.
(
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0installer\install.ps1" -Update %*
echo.
pause
exit /b
)
