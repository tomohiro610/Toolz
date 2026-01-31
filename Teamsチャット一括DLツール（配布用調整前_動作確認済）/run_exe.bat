@echo off
chcp 65001 >nul
echo === Microsoft Teams Chat Downloader ===
echo.

REM 実行可能ファイルのパスを取得
set SCRIPT_DIR=%~dp0
set EXE_PATH=%SCRIPT_DIR%dist\TeamsChatDownloader.exe

REM 実行可能ファイルの存在確認
if not exist "%EXE_PATH%" (
    echo エラー: 実行可能ファイルが見つかりません: %EXE_PATH%
    echo.
    echo 実行可能ファイルをビルドする必要があります。
    echo.
    echo 以下のいずれかの方法でビルドしてください:
    echo.
    echo [方法1] PowerShellでビルドスクリプトを実行:
    echo    powershell -ExecutionPolicy Bypass -File "%SCRIPT_DIR%build_exe.ps1"
    echo.
    echo [方法2] 手動でビルド:
    echo    1. PowerShellを開く
    echo    2. このフォルダに移動
    echo    3. .\build_exe.ps1 を実行
    echo.
    set /p BUILD_NOW="今すぐビルドを実行しますか？ (Y/N): "
    if /i "%BUILD_NOW%"=="Y" (
        echo.
        echo ビルドを開始します...
        echo.
        powershell -ExecutionPolicy Bypass -File "%SCRIPT_DIR%build_exe.ps1"
        if %ERRORLEVEL% NEQ 0 (
            echo.
            echo ビルドに失敗しました。エラーメッセージを確認してください。
            pause
            exit /b 1
        )
        echo.
        echo ビルドが完了しました。実行可能ファイルを起動します...
        echo.
    ) else (
        echo.
        echo ビルドをスキップしました。後で build_exe.ps1 を実行してください。
        pause
        exit /b 1
    )
    
    REM 再度存在確認
    if not exist "%EXE_PATH%" (
        echo.
        echo エラー: ビルド後も実行可能ファイルが見つかりません。
        pause
        exit /b 1
    )
)

REM 実行可能ファイルを実行
"%EXE_PATH%"

REM 終了コードを返す
exit /b %ERRORLEVEL%

