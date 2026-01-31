# Teamsチャット一括DLツール - 実行可能ファイルビルドスクリプト
# PyInstallerを使用して.exeファイルを作成します

Write-Host "=== Teamsチャット一括DLツール - ビルドスクリプト ===" -ForegroundColor Cyan
Write-Host ""

# Pythonのパスを検出
Write-Host "Pythonのパスを検出中..." -ForegroundColor Yellow
$pythonCmd = $null
$ErrorActionPreference = "SilentlyContinue"

# まず、コマンドラインから直接実行できるか確認
$testCommands = @("python", "python3", "py")
foreach ($cmd in $testCommands) {
    try {
        $version = & $cmd --version 2>&1
        if ($LASTEXITCODE -eq 0 -or ($version -match "Python" -and $version -notmatch "not recognized")) {
            $pythonCmd = $cmd
            Write-Host "Pythonが見つかりました: $version" -ForegroundColor Green
            break
        }
    } catch {
        continue
    }
}

# まだ見つからない場合、一般的なインストールパスを確認
if ($null -eq $pythonCmd) {
    $searchPaths = @()
    
    # ローカルAppDataのPython
    if (Test-Path "$env:LOCALAPPDATA\Programs\Python") {
        $searchPaths += "$env:LOCALAPPDATA\Programs\Python"
    }
    
    # Program FilesのPython
    if (Test-Path "$env:ProgramFiles\Python*") {
        $searchPaths += Get-ChildItem -Path "$env:ProgramFiles" -Filter "Python*" -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName }
    }
    
    # Program Files (x86)のPython
    $programFilesX86 = ${env:ProgramFiles(x86)}
    if ($programFilesX86 -and (Test-Path "${env:ProgramFiles(x86)}\Python*")) {
        $searchPaths += Get-ChildItem -Path "${env:ProgramFiles(x86)}" -Filter "Python*" -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName }
    }
    
    foreach ($basePath in $searchPaths) {
        if (Test-Path $basePath) {
            $pythonDirs = Get-ChildItem -Path $basePath -Directory -ErrorAction SilentlyContinue
            foreach ($dir in $pythonDirs) {
                $pythonExe = Join-Path $dir.FullName "python.exe"
                if (Test-Path $pythonExe) {
                    try {
                        $version = & $pythonExe --version 2>&1
                        if ($LASTEXITCODE -eq 0 -or $version -match "Python") {
                            $pythonCmd = $pythonExe
                            Write-Host "Pythonが見つかりました: $version" -ForegroundColor Green
                            break
                        }
                    } catch {
                        continue
                    }
                }
            }
            if ($null -ne $pythonCmd) { break }
        }
    }
}

# Pythonが見つからない場合、ポータブルPythonをダウンロード
if ($null -eq $pythonCmd) {
    Write-Host "Pythonが見つかりません。ポータブルPythonをダウンロードします..." -ForegroundColor Yellow
    Write-Host "（初回のみ、約20MBのダウンロードが必要です）" -ForegroundColor Gray
    
    $portablePythonDir = Join-Path $PSScriptRoot "portable_python"
    $pythonExe = Join-Path $portablePythonDir "python.exe"
    
    # 既にポータブルPythonが存在するか確認
    if (Test-Path $pythonExe) {
        try {
            $version = & $pythonExe --version 2>&1
            if ($LASTEXITCODE -eq 0 -or $version -match "Python") {
                $pythonCmd = $pythonExe
                Write-Host "ポータブルPythonが見つかりました: $version" -ForegroundColor Green
            }
        } catch {
            # 既存のポータブルPythonが壊れている可能性があるため、再ダウンロード
            Write-Host "既存のポータブルPythonに問題があるため、再ダウンロードします..." -ForegroundColor Yellow
            Remove-Item -Recurse -Force $portablePythonDir -ErrorAction SilentlyContinue
        }
    }
    
    # まだ見つからない場合、ダウンロード
    if ($null -eq $pythonCmd) {
        Write-Host "ポータブルPythonをダウンロード中..." -ForegroundColor Yellow
        
        # アーキテクチャを検出
        $arch = if ([Environment]::Is64BitOperatingSystem) { "amd64" } else { "win32" }
        
        # Python 3.11のEmbeddable Packageをダウンロード（安定版）
        $pythonVersion = "3.11.9"
        $pythonZipUrl = "https://www.python.org/ftp/python/$pythonVersion/python-$pythonVersion-embed-$arch.zip"
        $zipPath = Join-Path $env:TEMP "python-embed.zip"
        
        try {
            # ダウンロード
            Write-Host "ダウンロード中: $pythonZipUrl" -ForegroundColor Gray
            $ProgressPreference = 'SilentlyContinue'
            Invoke-WebRequest -Uri $pythonZipUrl -OutFile $zipPath -UseBasicParsing
            
            if (-not (Test-Path $zipPath)) {
                throw "ダウンロードに失敗しました"
            }
            
            # 展開
            Write-Host "展開中..." -ForegroundColor Yellow
            New-Item -ItemType Directory -Path $portablePythonDir -Force | Out-Null
            Expand-Archive -Path $zipPath -DestinationPath $portablePythonDir -Force
            
            # python311._pthファイルを修正（pipを使用可能にするため）
            $pthFile = Join-Path $portablePythonDir "python311._pth"
            if (Test-Path $pthFile) {
                $pthLines = Get-Content $pthFile
                $newPthContent = @()
                $siteAdded = $false
                
                foreach ($line in $pthLines) {
                    $newPthContent += $line
                    # python311.zipの行の後にimport siteを追加
                    if ($line -match "^python311\.zip" -and -not $siteAdded) {
                        $newPthContent += "import site"
                        $siteAdded = $true
                    }
                }
                
                # import siteがまだ追加されていない場合、最後に追加
                if (-not $siteAdded) {
                    $newPthContent += "import site"
                }
                
                Set-Content -Path $pthFile -Value $newPthContent
            }
            
            # get-pip.pyをダウンロードしてpipをインストール
            Write-Host "pipをインストール中..." -ForegroundColor Yellow
            $getPipUrl = "https://bootstrap.pypa.io/get-pip.py"
            $getPipPath = Join-Path $portablePythonDir "get-pip.py"
            Invoke-WebRequest -Uri $getPipUrl -OutFile $getPipPath -UseBasicParsing
            
            & $pythonExe $getPipPath --no-warn-script-location
            
            # 一時ファイルを削除
            Remove-Item $zipPath -ErrorAction SilentlyContinue
            Remove-Item $getPipPath -ErrorAction SilentlyContinue
            
            # 動作確認
            $version = & $pythonExe --version 2>&1
            if ($LASTEXITCODE -eq 0 -or $version -match "Python") {
                $pythonCmd = $pythonExe
                Write-Host "ポータブルPythonのセットアップが完了しました: $version" -ForegroundColor Green
            } else {
                throw "ポータブルPythonのセットアップに失敗しました"
            }
        } catch {
            Write-Host "エラー: ポータブルPythonのダウンロードに失敗しました: $_" -ForegroundColor Red
            Write-Host "" -ForegroundColor Yellow
            Write-Host "代替方法: Pythonを手動でインストールしてください" -ForegroundColor Yellow
            Write-Host "1. https://www.python.org/downloads/ からPythonをダウンロード" -ForegroundColor Gray
            Write-Host "2. インストール時に「Add Python to PATH」にチェックを入れる" -ForegroundColor Gray
            Write-Host "3. または、Microsoft StoreからPythonをインストール" -ForegroundColor Gray
            exit 1
        }
    }
}

# PyInstallerがインストールされているか確認
Write-Host ""
Write-Host "PyInstallerのインストール状況を確認中..." -ForegroundColor Yellow
try {
    $pyinstallerVersion = & $pythonCmd -m PyInstaller --version 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "PyInstallerが見つかりました: $pyinstallerVersion" -ForegroundColor Green
    } else {
        throw "PyInstaller not found"
    }
} catch {
    Write-Host "PyInstallerがインストールされていません。インストールします..." -ForegroundColor Yellow
    & $pythonCmd -m pip install pyinstaller
    if ($LASTEXITCODE -ne 0) {
        Write-Host "エラー: PyInstallerのインストールに失敗しました。" -ForegroundColor Red
        exit 1
    }
}

# 依存関係のインストール確認
Write-Host ""
Write-Host "依存関係を確認中..." -ForegroundColor Yellow
if (Test-Path "requirements.txt") {
    & $pythonCmd -m pip install -r requirements.txt
    if ($LASTEXITCODE -ne 0) {
        Write-Host "警告: 依存関係のインストールでエラーが発生しましたが、続行します。" -ForegroundColor Yellow
    }
} else {
    Write-Host "警告: requirements.txtが見つかりません。" -ForegroundColor Yellow
}

# 既存のビルド成果物をクリーンアップ
Write-Host ""
Write-Host "既存のビルド成果物をクリーンアップ中..." -ForegroundColor Yellow

# 既存の実行可能ファイルが実行中の場合、プロセスを終了
$exePath = "dist\TeamsChatDownloader.exe"
if (Test-Path $exePath) {
    Write-Host "既存の実行可能ファイルを確認中..." -ForegroundColor Yellow
    $processes = Get-Process -Name "TeamsChatDownloader" -ErrorAction SilentlyContinue
    if ($processes) {
        Write-Host "実行中のTeamsChatDownloaderプロセスを終了中..." -ForegroundColor Yellow
        $processes | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 2
    }
    # ファイルがロックされている場合、削除を試みる
    try {
        Remove-Item -Path $exePath -Force -ErrorAction Stop
        Write-Host "既存の実行可能ファイルを削除しました。" -ForegroundColor Green
    } catch {
        Write-Host "警告: 既存の実行可能ファイルを削除できませんでした。手動で終了してください。" -ForegroundColor Yellow
        Write-Host "ファイルが使用中の可能性があります。すべてのTeamsChatDownloaderプロセスを終了してから再試行してください。" -ForegroundColor Yellow
    }
}

if (Test-Path "build") {
    Remove-Item -Recurse -Force "build" -ErrorAction SilentlyContinue
}
if (Test-Path "dist") {
    Remove-Item -Recurse -Force "dist" -ErrorAction SilentlyContinue
}
if (Test-Path "__pycache__") {
    Remove-Item -Recurse -Force "__pycache__" -ErrorAction SilentlyContinue
}

# PyInstallerでビルド
Write-Host ""
Write-Host "実行可能ファイルをビルド中..." -ForegroundColor Yellow
Write-Host "（この処理には数分かかる場合があります）" -ForegroundColor Gray

$buildSuccess = $false
if (Test-Path "teams_scraper.spec") {
    & $pythonCmd -m PyInstaller teams_scraper.spec --clean
    if ($LASTEXITCODE -eq 0) {
        $buildSuccess = $true
    }
} else {
    # .specファイルがない場合は直接ビルド
    Write-Host "警告: teams_scraper.specが見つかりません。直接ビルドを試みます..." -ForegroundColor Yellow
    & $pythonCmd -m PyInstaller --name=TeamsChatDownloader --onefile --console --hidden-import=playwright --hidden-import=playwright.sync_api --hidden-import=markdownify --hidden-import=bs4 --hidden-import=beautifulsoup4 main.py
    if ($LASTEXITCODE -eq 0) {
        $buildSuccess = $true
    }
}

if ($buildSuccess) {
    Write-Host ""
    Write-Host "=== ビルド完了 ===" -ForegroundColor Green
    $exePath = "dist\TeamsChatDownloader.exe"
    if (Test-Path "$exePath") {
        $fileSize = (Get-Item $exePath).Length / 1MB
        Write-Host "実行可能ファイル: $exePath" -ForegroundColor Green
        Write-Host "ファイルサイズ: $([math]::Round($fileSize, 2)) MB" -ForegroundColor Gray
        Write-Host ""
        Write-Host "注意事項:" -ForegroundColor Yellow
        Write-Host "- Playwrightのブラウザバイナリは実行時に自動的にダウンロードされます。" -ForegroundColor Yellow
        Write-Host "- 初回実行時はインターネット接続が必要です（約100MBのダウンロード）。" -ForegroundColor Yellow
        Write-Host "- 実行可能ファイルと一緒にoutputフォルダも配布してください。" -ForegroundColor Yellow
    }
    else {
        Write-Host "警告: 実行可能ファイルが見つかりません。" -ForegroundColor Yellow
    }
} else {
    Write-Host ""
    Write-Host "=== ビルドエラー ===" -ForegroundColor Red
    Write-Host "ビルドに失敗しました。エラーメッセージを確認してください。" -ForegroundColor Red
    Write-Host ""
    Write-Host "トラブルシューティング:" -ForegroundColor Yellow
    Write-Host "1. すべての依存関係がインストールされているか確認: $pythonCmd -m pip list" -ForegroundColor Gray
    Write-Host "2. PyInstallerを最新版に更新: $pythonCmd -m pip install --upgrade pyinstaller" -ForegroundColor Gray
    Write-Host "3. クリーンビルドを試す: Remove-Item -Recurse -Force build, dist, __pycache__" -ForegroundColor Gray
    exit 1
}
