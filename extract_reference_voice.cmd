@echo off
setlocal

set "SCRIPT=F:\AI_Workspace\extract_reference_voice.ps1"

if "%~1"=="" (
    set /p INPUT_PATH=Please enter the full path to a video or audio file: 
) else (
    set "INPUT_PATH=%~1"
)

if not exist "%INPUT_PATH%" (
    echo Input file not found: "%INPUT_PATH%"
    pause
    exit /b 1
)

powershell -ExecutionPolicy Bypass -File "%SCRIPT%" -InputPath "%INPUT_PATH%"
set "EXIT_CODE=%ERRORLEVEL%"

if not "%EXIT_CODE%"=="0" (
    echo.
    echo Extraction failed with exit code %EXIT_CODE%.
    pause
    exit /b %EXIT_CODE%
)

echo.
echo Extraction finished.
pause
