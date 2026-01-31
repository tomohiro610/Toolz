# Teamsチャット一括DLツール - 実行スクリプト
# 実行可能ファイル（.exe）を実行します

param(
    [string]$ChatUrl = "",
    [string]$OutputDir = ""
)

$ErrorActionPreference = "Stop"

# スクリプトのディレクトリを取得
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ExePath = Join-Path $ScriptDir "dist\TeamsChatDownloader.exe"

# 実行可能ファイルの存在確認
if (-not (Test-Path $ExePath)) {
    Write-Host "エラー: 実行可能ファイルが見つかりません: $ExePath" -ForegroundColor Red
    Write-Host ""
    Write-Host "まず build_exe.ps1 を実行してビルドしてください。" -ForegroundColor Yellow
    exit 1
}

Write-Host "=== Microsoft Teams Chat Downloader ===" -ForegroundColor Cyan
Write-Host ""

# 実行可能ファイルを実行
if ($ChatUrl -ne "" -and $OutputDir -ne "") {
    # パラメータが指定されている場合（将来的な拡張用）
    Write-Host "実行可能ファイルを起動中..." -ForegroundColor Yellow
    & $ExePath
} else {
    # 通常の実行（対話形式）
    Write-Host "実行可能ファイルを起動中..." -ForegroundColor Yellow
    & $ExePath
}

# 終了コードを返す
exit $LASTEXITCODE

