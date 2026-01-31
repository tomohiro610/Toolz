import time
import os
import re
from playwright.sync_api import sync_playwright
from markdownify import markdownify as md
from bs4 import BeautifulSoup

def find_system_browser():
    """
    システムにインストールされているChromeまたはEdgeブラウザのパスを検索
    """
    # Chromeのパス
    chrome_paths = [
        r"C:\Program Files\Google\Chrome\Application\chrome.exe",
        r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
        os.path.expanduser(r"~\AppData\Local\Google\Chrome\Application\chrome.exe"),
    ]
    
    for path in chrome_paths:
        if os.path.exists(path):
            return path, "chrome"
    
    # Edgeのパス
    edge_paths = [
        r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
        r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
        os.path.expanduser(r"~\AppData\Local\Microsoft\Edge\Application\msedge.exe"),
    ]
    
    for path in edge_paths:
        if os.path.exists(path):
            return path, "msedge"
    
    return None, None

def ensure_system_browser():
    """
    システムにインストールされているChromeまたはEdgeブラウザが使用可能か確認
    """
    try:
        from playwright.sync_api import sync_playwright
        browser_path, browser_type = find_system_browser()
        
        if not browser_path:
            print("エラー: システムにChromeまたはEdgeブラウザが見つかりません。")
            print("")
            print("以下のいずれかをインストールしてください:")
            print("  - Google Chrome: https://www.google.com/chrome/")
            print("  - Microsoft Edge: https://www.microsoft.com/edge")
            print("")
            return False
        
        # ブラウザが使用可能か確認
        with sync_playwright() as p:
            try:
                browser_name = "Chrome" if browser_type == "chrome" else "Edge"
                print(f"システムの{browser_name}ブラウザを使用します: {browser_path}")
                
                if browser_type == "chrome":
                    # Chromeの場合
                    try:
                        browser = p.chromium.launch(
                            headless=True,
                            executable_path=browser_path
                        )
                        browser.close()
                        return True
                    except Exception:
                        # executable_pathが動作しない場合、channelパラメータを試す
                        browser = p.chromium.launch(headless=True, channel="chrome")
                        browser.close()
                        return True
                else:
                    # Edgeの場合
                    try:
                        browser = p.chromium.launch(
                            headless=True,
                            executable_path=browser_path
                        )
                        browser.close()
                        return True
                    except Exception:
                        # executable_pathが動作しない場合、channelパラメータを試す
                        browser = p.chromium.launch(headless=True, channel="msedge")
                        browser.close()
                        return True
            except Exception as e:
                browser_name = "Chrome" if browser_type == "chrome" else "Edge"
                print(f"エラー: {browser_name}ブラウザの起動に失敗しました: {e}")
                print("")
                print(f"{browser_name}が正しくインストールされているか確認してください。")
                print("")
                return False
    except Exception as e:
        print(f"エラー: ブラウザの確認中にエラーが発生しました: {e}")
        import traceback
        traceback.print_exc()
        return False

def sanitize_filename(filename):
    return re.sub(r'[\\/*?:"<>|]', "", filename)

def scrape_teams_chat(chat_url, output_dir):
    """
    TeamsのチャットをスクレイピングしてMDファイルに保存する
    """
    print(f"Output directory: {output_dir}")
    os.makedirs(output_dir, exist_ok=True)
    
    # システムブラウザの確認
    if not ensure_system_browser():
        print("エラー: ブラウザのセットアップに失敗しました。")
        return
    
    # システムのブラウザのパスとタイプを取得
    browser_path, browser_type = find_system_browser()
    
    if not browser_path:
        print("エラー: ブラウザが見つかりません。")
        return
    
    with sync_playwright() as p:
        # ブラウザ起動
        print("Launching browser...")
        if browser_type == "chrome":
            # Chromeを使用
            try:
                browser = p.chromium.launch(
                    headless=False,
                    executable_path=browser_path
                )
            except Exception:
                # executable_pathが動作しない場合、channelパラメータを試す
                browser = p.chromium.launch(headless=False, channel="chrome")
        else:
            # Edgeを使用
            try:
                browser = p.chromium.launch(
                    headless=False,
                    executable_path=browser_path
                )
            except Exception:
                # executable_pathが動作しない場合、channelパラメータを試す
                browser = p.chromium.launch(headless=False, channel="msedge")
        context = browser.new_context(viewport={'width': 1280, 'height': 800})
        page = context.new_page()
        
        print(f"Navigating to URL: {chat_url}")
        page.goto(chat_url)
        
        print("Please log in to Microsoft Teams in the browser window.")
        print("Waiting for chat content to appear... (Time limit: 20 minutes)")
        
        # 複数のセレクタ候補
        # 1. data-tid="chat-pane-content" (旧)
        # 2. .ui-chat__message-list (一般的)
        # 3. role="main" (汎用)
        # 4. text="Type a new message" (入力欄)
        
        target_selector = ""
        
        # ログイン完了・チャット表示の待機ループ (20分)
        # genericな role="main" はログイン画面でもヒットしてしまうため、
        # より具体的なチャット要素 (メッセージリストや入力欄など) をポーリングで探す
        
        wait_start_time = time.time()
        timeout_seconds = 1200 # 20 minutes
        chat_found = False
        
        print("Polling for specific chat elements (waiting for login/MFA completion)...")
        
        while time.time() - wait_start_time < timeout_seconds:
            # 経過時間を30秒ごとに表示
            elapsed = int(time.time() - wait_start_time)
            if elapsed > 0 and elapsed % 30 == 0:
                print(f"Waiting... ({elapsed // 60}m {elapsed % 60}s elapsed)")

            # 複数のセレクタ候補をチェック
            possible_selectors = [
                '[data-tid="chat-pane-content"]', # Old generic
                '[aria-label="Type a new message"]', # Input box
                '[data-tid="message-pane-list-viewport"]', # Message list viewport
                '.ui-chat__message-list', # Common class
                'div[role="list"][aria-label*="message"]', # Message list with aria label
                'div[role="main"][aria-label="Chat"]' # Main role only if labeled Chat
            ]
            
            for selector in possible_selectors:
                if page.locator(selector).count() > 0:
                    try:
                        # 要素が見えていないと意味がないので is_visible もチェック
                        if page.locator(selector).first.is_visible():
                            target_selector = selector
                            chat_found = True
                            print(f"Chat UI detected! (Selector: {selector})")
                            break
                    except:
                        pass
            
            if chat_found:
                break
                
            time.sleep(2)
            
        if not chat_found:
            print("timeout: Chat UI was not detected within the time limit.")
            # 念のため最後にbodyをターゲットにするか、エラーとして終了するか
            # ここではエラーとしてスクショを撮る
            debug_screenshot = os.path.join(output_dir, "timeout_error.png")
            page.screenshot(path=debug_screenshot)
            print(f"Saved timeout screenshot to {debug_screenshot}")
            
            # 救済措置: bodyを指定して続行試行してみる
            print("Attempting to proceed with 'body' as fallback...")
            target_selector = "body"

        # 安定のために少し待機
        time.sleep(5)
        print("Main content loaded.")

        # ログファイル設定
        log_file = os.path.join(output_dir, "process_log.txt")
        def log(msg):
            print(msg)
            try:
                with open(log_file, "a", encoding="utf-8") as f:
                    f.write(f"{time.strftime('%H:%M:%S')} - {msg}\n")
            except:
                pass

        # メッセージ抽出用の一時ストレージ (重複排除用)
        # Key: (timestamp, author, content_hash) or simply unique string if available
        # ここではシンプルに "timestamp-author-content_preview" をキーにするか、
        # 可能なら data-mid を使いたいが、DOMにない場合もあるので、
        # 確実性の高い "message_id" (data-mid) があればそれ、なければ "timestamp-author-content" のハッシュを使う
        all_messages = {}

        def extract_messages(current_page, storage):
            """現在のページ表示からメッセージを抽出してstorageに追加する"""
            try:
                # 高速化のため、現在見えているメッセージ要素だけを取得
                # evaluateを使ってブラウザ側でデータ抽出を行うのが最も高速かつ安定する
                # (Python側でElementHandleを大量に扱うと遅くなるため)
                
                msgs_data = current_page.evaluate("""() => {
                    const results = [];
                    // メッセージラッパーを取得
                    const wrappers = document.querySelectorAll('[data-testid="message-wrapper"], .ui-chat__message-list > div');
                    
                    wrappers.forEach(msg => {
                        try {
                            // ID
                            const mid = msg.getAttribute('data-mid') || msg.getAttribute('id');
                            
                            // Author
                            const authorElem = msg.querySelector('[data-tid="message-author-name"]');
                            const author = authorElem ? authorElem.innerText.trim() : "Unknown";
                            
                            // Time
                            const timeElem = msg.querySelector('time');
                            const timestamp = timeElem ? timeElem.getAttribute('datetime') : "";
                            const timeDisplay = timeElem ? timeElem.innerText.trim() : "Unknown";
                            
                            // Content HTML (for markdown conversion later)
                            // 本文
                            let contentHtml = "";
                            const bodyElem = msg.querySelector('[id^="content-"]');
                            if (bodyElem) contentHtml += bodyElem.outerHTML;
                            
                            // 添付など
                            const attachElem = msg.querySelector('[id^="attachments-"]');
                            if (attachElem) contentHtml += attachElem.outerHTML;
                            
                            // フォールバック: Wrapperまるごと (ただしAuthor/Timeは除く工夫が必要だが、
                            // ここでは簡易的にinnerHTMLをとる)
                            if (!contentHtml) {
                                const clone = msg.cloneNode(true);
                                // ノイズ削除
                                const noises = clone.querySelectorAll('[data-tid="message-author-name"], time, [data-tid="diverse-reaction-summary"], [data-tid="message-actions-menu-hidden-button"], .fui-Avatar, button, svg');
                                noises.forEach(n => n.remove());
                                contentHtml = clone.innerHTML;
                            }
                            
                            if (timestamp) {
                                    results.push({
                                    mid: mid,
                                    author: author,
                                    timestamp: timestamp,
                                    timeDisplay: timeDisplay,
                                    html: contentHtml
                                });
                            }
                        } catch (e) {
                            // ignore error in loop
                        }
                    });
                    return results;
                }""")
                
                count_new = 0
                for m in msgs_data:
                    # ユニークキーの生成
                    # timestamp + author + contentの先頭部分などでユニーク性を担保
                    # data-midがあればそれがベスト
                    unique_key = m.get('mid')
                    if not unique_key:
                        # midがない場合のフォールバック: datetime + author
                        unique_key = f"{m['timestamp']}_{m['author']}"
                    
                    if unique_key not in storage:
                        # Markdown変換はPython側で行う
                        try:
                            md_text = md(m['html'], heading_style="ATX").strip()
                            # 空行の整理
                            md_text = re.sub(r'\n{3,}', '\n\n', md_text)
                            
                            m['markdown'] = md_text
                            storage[unique_key] = m
                            count_new += 1
                        except:
                            pass
                
                return count_new
            except Exception as e:
                print(f"Error in extract_messages: {e}")
                return 0

        try:
            log("Starting scroll and extraction process...")
            
            # メッセージのIDまたは日時を取得する関数 (最上部のメッセージ判定用)
            def get_first_message_info():
                try:
                    first_msg = page.locator('[data-testid="message-wrapper"]').first
                    if first_msg.count() > 0:
                        timestamp = first_msg.locator("time").get_attribute("datetime")
                        text = first_msg.text_content()[:20]
                        return f"{timestamp}-{text}"
                except:
                    pass
                return None

            # スクロール可能な要素を特定するJS
            find_scroll_container_js = """
            () => {
                const selectors = [
                    '[data-tid="message-pane-list-viewport"]',
                    '.ui-chat__message-list', 
                    '#chat-pane-list',
                    'div[role="main"]',
                    '.fui-FluentProvider'
                ];
                
                for (const sel of selectors) {
                    const el = document.querySelector(sel);
                    if (el) {
                        const style = window.getComputedStyle(el);
                        if ((style.overflowY === 'scroll' || style.overflowY === 'auto') && el.scrollHeight > el.clientHeight) {
                            return sel;
                        }
                    }
                }
                return 'body';
            }
            """
            
            try:
                scroll_selector = page.evaluate(find_scroll_container_js)
                log(f"Identified scrollable container: {scroll_selector}")
            except Exception as e:
                log(f"Error identifying scroll container: {e}")
                scroll_selector = 'body'

            last_first_msg_info = get_first_message_info()
            log(f"Initial top message info: {last_first_msg_info}")
            
            # ★初期ロード分の取得
            new_collected = extract_messages(page, all_messages)
            log(f"Initial extraction: {new_collected} messages. (Total: {len(all_messages)})")
            
            no_change_count = 0
            max_no_change = 10 
            
            while True:
                # 最上部へスクロール
                try:
                    if scroll_selector == 'body':
                        page.evaluate("window.scrollTo(0, 0)")
                    else:
                        page.evaluate(f"""
                            var el = document.querySelector('{scroll_selector}');
                            el.scrollTop = 100;
                            setTimeout(() => {{ el.scrollTop = 0; }}, 100);
                        """)
                except Exception as e:
                    log(f"Scroll error: {e}")
                    # ページが閉じている場合に備えて安全に実行
                    try:
                        page.keyboard.press("PageUp")
                    except:
                        log("Failed to use keyboard scroll (Page might be closed).")
                        break # ループを抜ける

                # ロード待機ループ (少し短くして、抽出頻度を上げる)
                wait_start = time.time()
                has_changed = False
                
                while time.time() - wait_start < 5: # 10秒 -> 5秒に短縮
                    current_first_msg_info = get_first_message_info()
                    if current_first_msg_info != last_first_msg_info:
                        has_changed = True
                        last_first_msg_info = current_first_msg_info
                        break
                    time.sleep(0.5)
                
                # ★スクロールの都度、メッセージを抽出・保存する (Virtual DOM対策)
                extracted_count = extract_messages(page, all_messages)
                if extracted_count > 0:
                    log(f"Extracted {extracted_count} new messages. (Total: {len(all_messages)})")
                
                if has_changed:
                    log(f"Newer messages loaded (Top changed). Current top: {last_first_msg_info}")
                    no_change_count = 0
                else:
                    no_change_count += 1
                    log(f"Top message did not change ({no_change_count}/{max_no_change})")
                    try:
                        page.mouse.wheel(0, -5000)
                        time.sleep(2)
                    except:
                            pass
                
                if no_change_count >= max_no_change:
                    log("Reached the top of chat history (or timed out waiting for load).")
                    break
                    
                time.sleep(1)

            log("Finished scrolling.")
            
            # 最終的なメッセージの整形と出力
            log(f"Total collected messages: {len(all_messages)}")
            
            if not all_messages:
                log("WARNING: No messages collected via incremental scraping. Fallback to full page snapshot.")
                    # コンテンツ取得 (Fallback)
                try:
                    content_html = page.inner_html(target_selector) if target_selector else page.content()
                    soup = BeautifulSoup(content_html, 'html.parser')
                    # ... (既存のFull Page Logic - 簡略化のためここでは省略し、なるべくIncrementalで取る)
                    markdown_text = md(str(soup), heading_style="ATX")
                    clean_markdown = re.sub(r'\n{3,}', '\n\n', markdown_text).strip()
                except Exception as e:
                    log(f"Fallback extraction failed: {e}")
                    clean_markdown = ""
            else:
                # タイムスタンプ順にソート (YYYY-MM-DDTHH:MM:SS...)
                sorted_msgs = sorted(all_messages.values(), key=lambda x: x['timestamp'])
                
                formatted_messages = []
                for m in sorted_msgs:
                    # フォーマット:
                    # ## 投稿日:YYYY-MM-DD...----投稿者: Name
                    # Body
                    
                    # timestampを読みやすく変換してもよいが、一旦そのまま or timeDisplayを使う
                    # timeDisplayは "2023/06/13 19:19" のような形式かもしれないし "昨日 19:19" かもしれない
                    # ここでは timestamp 属性 (ISO) を優先しつつ見やすくする
                    ts_str = m.get('timeDisplay') or m['timestamp']
                    
                    fmt = f"## 投稿日:{ts_str}----投稿者: {m['author']}\n\n{m['markdown']}"
                    formatted_messages.append(fmt)
                
                clean_markdown = "\n\n".join(formatted_messages)

            if not clean_markdown:
                log("WARNING: Extracted markdown is empty!")
            else:
                log(f"Extracted {len(clean_markdown)} chars of content.")

            output_file = os.path.join(output_dir, "chat_history.md")
            with open(output_file, "w", encoding="utf-8") as f:
                f.write(f"# Teams Chat History\n\nURL: {chat_url}\n\n---\n\n")
                f.write(clean_markdown)
                
            log(f"Successfully saved to {output_file}")
            
        except Exception as e:
            log(f"CRITICAL ERROR: {e}")
            import traceback
            log(traceback.format_exc())
            
        try:
            browser.close()
        except:
            log("Browser already closed.")

if __name__ == "__main__":
    # Test execution
    pass
