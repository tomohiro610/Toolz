@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

cd /d "%~dp0"

set PYTHON_DIR=portable_python
set PYTHON_VERSION=3.11.9
set PYTHON_URL=https://www.python.org/ftp/python/%PYTHON_VERSION%/python-%PYTHON_VERSION%-embed-amd64.zip
set PYTHON_ZIP=python-embed.zip
set GET_PIP_URL=https://bootstrap.pypa.io/get-pip.py
set GET_PIP_SCRIPT=get-pip.py

echo ========================================
echo Microsoft Teams Chat Downloader
echo ========================================
echo.

REM ポータブルPythonが存在しない場合、ダウンロードとセットアップを実行
if not exist "%PYTHON_DIR%\python.exe" (
    echo [1/4] ポータブルPythonをダウンロードしています...
    echo ダウンロードURL: %PYTHON_URL%
    echo この処理には数分かかる場合があります...
    echo.
    
    REM PowerShellでダウンロード
    powershell -NoProfile -ExecutionPolicy Bypass -Command ^
        "$ProgressPreference = 'SilentlyContinue'; ^
         try { ^
             Invoke-WebRequest -Uri '%PYTHON_URL%' -OutFile '%PYTHON_ZIP%' -UseBasicParsing; ^
             Write-Host 'ダウンロード完了' ^
         } catch { ^
             Write-Host 'エラー: ダウンロードに失敗しました' -ForegroundColor Red; ^
             Write-Host $_.Exception.Message -ForegroundColor Red; ^
             exit 1 ^
         }"
    
    if errorlevel 1 (
        echo.
        echo エラー: ポータブルPythonのダウンロードに失敗しました。
        echo インターネット接続を確認してください。
        pause
        exit /b 1
    )
    
    echo.
    echo [2/4] ポータブルPythonを解凍しています...
    if exist "%PYTHON_DIR%" rmdir /s /q "%PYTHON_DIR%"
    powershell -NoProfile -ExecutionPolicy Bypass -Command ^
        "Expand-Archive -Path '%PYTHON_ZIP%' -DestinationPath '%PYTHON_DIR%' -Force"
    
    if errorlevel 1 (
        echo エラー: 解凍に失敗しました。
        pause
        exit /b 1
    )
    
    del "%PYTHON_ZIP%" 2>nul
    
    echo.
    echo [3/4] pipをセットアップしています...
    
    REM get-pip.pyをダウンロード
    powershell -NoProfile -ExecutionPolicy Bypass -Command ^
        "$ProgressPreference = 'SilentlyContinue'; ^
         try { ^
             Invoke-WebRequest -Uri '%GET_PIP_URL%' -OutFile '%GET_PIP_SCRIPT%' -UseBasicParsing; ^
             Write-Host 'get-pip.pyをダウンロードしました' ^
         } catch { ^
             Write-Host 'エラー: get-pip.pyのダウンロードに失敗しました' -ForegroundColor Red; ^
             exit 1 ^
         }"
    
    if errorlevel 1 (
        echo エラー: get-pip.pyのダウンロードに失敗しました。
        pause
        exit /b 1
    )
    
    REM pipをインストール
    "%PYTHON_DIR%\python.exe" "%GET_PIP_SCRIPT%"
    del "%GET_PIP_SCRIPT%" 2>nul
    
    if errorlevel 1 (
        echo エラー: pipのインストールに失敗しました。
        pause
        exit /b 1
    )
    
    echo.
    echo [4/4] 必要なパッケージをインストールしています...
    echo この処理には数分かかる場合があります...
    echo.
    
    "%PYTHON_DIR%\python.exe" -m pip install --quiet --upgrade pip
    "%PYTHON_DIR%\python.exe" -m pip install --quiet -r requirements.txt
    
    if errorlevel 1 (
        echo エラー: パッケージのインストールに失敗しました。
        pause
        exit /b 1
    )
    
    echo.
    echo セットアップが完了しました！
    echo.
) else (
    echo ポータブルPythonが見つかりました。プログラムを起動します...
    echo.
)

REM メインプログラムを実行
"%PYTHON_DIR%\python.exe" main.py

if errorlevel 1 (
    echo.
    echo エラーが発生しました。
    pause
    exit /b 1
)

pause
