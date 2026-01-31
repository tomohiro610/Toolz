@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

:: Switch to script directory
cd /d "%~dp0"

set PYTHON_DIR=portable_python
set PYTHON_URL=https://www.python.org/ftp/python/3.11.9/python-3.11.9-embed-amd64.zip
set PYTHON_ZIP=python-embed.zip
set GET_PIP_URL=https://bootstrap.pypa.io/get-pip.py
set GET_PIP_SCRIPT=get-pip.py

echo ========================================
echo Microsoft Teams Chat Downloader
echo ========================================
echo.

:: 1. Force Setup if pip is missing
if not exist "%PYTHON_DIR%\Scripts\pip.exe" (
    echo [Setup] Initializing environment...
    
    if not exist "%PYTHON_DIR%\python.exe" (
        echo [1/3] Downloading Portable Python...
        powershell -NoProfile -ExecutionPolicy Bypass -Command "$ProgressPreference = 'SilentlyContinue'; Invoke-WebRequest -Uri '%PYTHON_URL%' -OutFile '%PYTHON_ZIP%' -UseBasicParsing"
        
        echo [2/3] Extracting...
        if exist "%PYTHON_DIR%" rmdir /s /q "%PYTHON_DIR%"
        powershell -NoProfile -ExecutionPolicy Bypass -Command "Expand-Archive -Path '%PYTHON_ZIP%' -DestinationPath '%PYTHON_DIR%' -Force"
        del "%PYTHON_ZIP%" 2>nul
    )

    :: Fix ._pth BEFORE installing pip
    echo [2.5/3] Configuring Python path...
    for %%f in ("%PYTHON_DIR%\python*._pth") do (
        echo python311.zip> "%%f"
        echo import site>> "%%f"
        echo .>> "%%f"
    )

    echo [3/3] Installing pip...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "$ProgressPreference = 'SilentlyContinue'; Invoke-WebRequest -Uri '%GET_PIP_URL%' -OutFile '%GET_PIP_SCRIPT%' -UseBasicParsing"
    "%PYTHON_DIR%\python.exe" "%GET_PIP_SCRIPT%" --no-warn-script-location
    del "%GET_PIP_SCRIPT%" 2>nul
)

:: 2. Ensure configuration is correct
for %%f in ("%PYTHON_DIR%\python*._pth") do (
    echo python311.zip> "%%f"
    echo import site>> "%%f"
    echo .>> "%%f"
)

:: 3. Install/Update requirements
echo Checking dependencies...
"%PYTHON_DIR%\python.exe" -m pip install -r requirements.txt --quiet --no-warn-script-location
"%PYTHON_DIR%\python.exe" -m playwright install chromium

:: 4. Run Main
echo Starting program...
echo.
"%PYTHON_DIR%\python.exe" main.py

if %ERRORLEVEL% neq 0 (
    echo.
    echo Program exited with error code: %ERRORLEVEL%
    pause
)

pause
