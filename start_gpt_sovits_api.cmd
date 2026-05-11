@echo off
setlocal

set "WORKSPACE=F:\AI_Workspace"
set "PS_SCRIPT=%WORKSPACE%\start_gpt_sovits_api.ps1"
set "PORT=9880"
set "NO_PAUSE="

if /I "%~1"=="--no-pause" set "NO_PAUSE=1"

if not exist "%PS_SCRIPT%" (
    echo [ERROR] Missing script: %PS_SCRIPT%
    call :maybe_pause
    exit /b 1
)

for /f "tokens=5" %%P in ('netstat -ano ^| findstr ":%PORT%" ^| findstr "LISTENING"') do set "EXISTING_PID=%%P"

if defined EXISTING_PID (
    echo [INFO] GPT-SoVITS API is already listening on http://127.0.0.1:%PORT%
    echo [INFO] Existing PID: %EXISTING_PID%
    call :maybe_pause
    exit /b 0
)

where pwsh >nul 2>nul
if "%ERRORLEVEL%"=="0" (
    set "PS_EXE=pwsh"
) else (
    set "PS_EXE=powershell"
)

echo [INFO] Starting GPT-SoVITS API...
echo [INFO] Docs: http://127.0.0.1:%PORT%/docs
echo [INFO] Close the service window or run stop_gpt_sovits_api.cmd to stop it.
echo.

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File "%PS_SCRIPT%"
set "EXITCODE=%ERRORLEVEL%"

if not "%EXITCODE%"=="0" (
    echo.
    echo [ERROR] Start script exited with code %EXITCODE%.
    call :maybe_pause
)

exit /b %EXITCODE%

:maybe_pause
if defined NO_PAUSE exit /b 0
echo.
pause
exit /b 0
