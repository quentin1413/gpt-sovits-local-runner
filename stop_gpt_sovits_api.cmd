@echo off
setlocal

set "PORT=9880"
set "NO_PAUSE="

if /I "%~1"=="--no-pause" set "NO_PAUSE=1"

for /f "tokens=5" %%P in ('netstat -ano ^| findstr ":%PORT%" ^| findstr "LISTENING"') do set "API_PID=%%P"

if not defined API_PID (
    echo [INFO] No GPT-SoVITS API process is listening on port %PORT%.
    call :maybe_pause
    exit /b 0
)

echo [INFO] Stopping GPT-SoVITS API on port %PORT%...
taskkill /PID %API_PID% /F >nul
if not "%ERRORLEVEL%"=="0" (
    echo [ERROR] Failed to stop PID %API_PID%.
    call :maybe_pause
    exit /b 1
)

echo [INFO] Stopped PID %API_PID%.
call :maybe_pause
exit /b 0

:maybe_pause
if defined NO_PAUSE exit /b 0
echo.
pause
exit /b 0
