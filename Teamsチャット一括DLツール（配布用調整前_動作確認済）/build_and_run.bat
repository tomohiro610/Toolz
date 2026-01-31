@echo off
chcp 65001 >nul
echo === Teamsチャット一括DLツール - ビルド＆実行 ===
echo.

REM スクリプトのディレクトリを取得
set SCRIPT_DIR=%~dp0

REM ビルドスクリプトの存在確認
if not exist "%SCRIPT_DIR%build_exe.ps1" (
    echo エラー: build_exe.ps1 が見つかりません。
    pause
    exit /b 1
)

echo 実行可能ファイルをビルドします...
echo.
powershell -ExecutionPolicy Bypass -File "%SCRIPT_DIR%build_exe.ps1"

if %ERRORLEVEL% NEQ 0 (
    echo.
    echo ビルドに失敗しました。
    pause
    exit /b 1
)

echo.
echo ビルドが完了しました。実行可能ファイルを起動します...
echo.
timeout /t 2 /nobreak >nul

REM 実行可能ファイルを実行
set EXE_PATH=%SCRIPT_DIR%dist\TeamsChatDownloader.exe
if exist "%EXE_PATH%" (
    "%EXE_PATH%"
) else (
    echo エラー: 実行可能ファイルが見つかりません: %EXE_PATH%
    pause
    exit /b 1
)

