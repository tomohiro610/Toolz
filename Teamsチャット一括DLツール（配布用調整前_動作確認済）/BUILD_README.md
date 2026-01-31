# 実行可能ファイル（.exe）のビルド方法

このプロジェクトをPythonがインストールされていない環境で実行するために、実行可能ファイル（.exe）を作成できます。

## 前提条件

ビルドを行う環境には以下が必要です：

- **Python 3.8以上**（インストールされていない場合、自動的にポータブルPythonがダウンロードされます）
- インターネット接続（依存関係とポータブルPythonのダウンロード用）

**注意：** Pythonがインストールされていない環境でも、ビルドスクリプトが自動的にポータブルPython（Embeddable Python）をダウンロードして使用します。初回のみ約20MBのダウンロードが必要です。

## ビルド手順

### 自動ビルド（推奨）

PowerShellで以下を実行：

```powershell
.\build_exe.ps1
```

または、バッチファイルを使用：

```cmd
build_and_run.bat
```

**ビルドスクリプトの機能：**
- Pythonの自動検出（システムにインストールされている場合）
- Pythonが見つからない場合、自動的にポータブルPythonをダウンロード
- 必要な依存関係（PyInstaller、requirements.txtのパッケージ）の自動インストール
- Playwrightブラウザの自動インストール
- 実行可能ファイルの自動ビルド

### 手動ビルド（上級者向け）

Pythonが既にインストールされている場合：

```powershell
# 依存関係のインストール
pip install -r requirements.txt
pip install pyinstaller
playwright install chromium

# ビルド
pyinstaller teams_scraper.spec --clean
```

または、手動でPyInstallerを実行：

```powershell
pyinstaller teams_scraper.spec --clean
```

### 3. ビルド結果

ビルドが成功すると、`dist`フォルダに`TeamsChatDownloader.exe`が作成されます。

## 実行方法

### 方法1: PowerShellスクリプトを使用

```powershell
.\run_teams_scraper.ps1
```

### 方法2: 直接実行

```powershell
.\dist\TeamsChatDownloader.exe
```

## 配布方法

顧客環境に配布する場合は、以下を配布してください：

1. `dist\TeamsChatDownloader.exe` - 実行可能ファイル
2. `output`フォルダ（空でOK）- 出力先フォルダ

**注意事項：**

- 初回実行時、Playwrightのブラウザバイナリが自動的にダウンロードされます（約100MB）
- インターネット接続が必要です
- ダウンロードされたブラウザはユーザーのホームディレクトリに保存されます

## トラブルシューティング

### ビルドエラーが発生する場合

1. **Pythonが見つからない場合：**
   - ビルドスクリプトが自動的にポータブルPythonをダウンロードしようとします
   - インターネット接続を確認してください
   - ファイアウォールやプロキシの設定を確認してください
   - 手動でPythonをインストールすることも可能です（https://www.python.org/downloads/）

2. **依存関係のエラー：**
   - すべての依存関係がインストールされているか確認：
     ```powershell
     python -m pip list
     ```
   - PyInstallerを最新版に更新：
     ```powershell
     python -m pip install --upgrade pyinstaller
     ```

3. **クリーンビルドを試す：**
   ```powershell
   Remove-Item -Recurse -Force build, dist, __pycache__, portable_python
   .\build_exe.ps1
   ```

4. **ポータブルPythonの問題：**
   - `portable_python`フォルダを削除して再ダウンロード：
     ```powershell
     Remove-Item -Recurse -Force portable_python
     .\build_exe.ps1
     ```

### 実行時エラーが発生する場合

- 実行可能ファイルと同じディレクトリに`output`フォルダを作成してください
- ウイルス対策ソフトが実行をブロックしている可能性があります
- 管理者権限で実行してみてください

