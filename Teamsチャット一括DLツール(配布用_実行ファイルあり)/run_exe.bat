@echo off
chcp 65001 >nul
echo === Microsoft Teams Chat Downloader ===
echo.

REM 実行可能ファイルのパスを取得
set SCRIPT_DIR=%~dp0
set EXE_PATH=%SCRIPT_DIR%TeamsChatDownloader.exe

REM 実行可能ファイルの存在確認
if not exist "%EXE_PATH%" (
    echo エラー: 実行可能ファイルが見つかりません: %EXE_PATH%
    pause
    exit /b 1
)

REM 実行可能ファイルを実行
"%EXE_PATH%"

REM 終了コードを返す
exit /b %ERRORLEVEL%
