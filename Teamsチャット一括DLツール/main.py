import os
import sys
import datetime
from teams_scraper import scrape_teams_chat

def get_base_path():
    """
    PyInstallerで実行される場合と通常実行の場合の両方に対応
    """
    if getattr(sys, 'frozen', False):
        # PyInstallerでバンドルされた場合
        base_path = os.path.dirname(sys.executable)
    else:
        # 通常のPython実行の場合
        base_path = os.path.dirname(os.path.abspath(__file__))
    return base_path

def main():
    print("=== Microsoft Teams Chat Downloader ===")
    url = input("Please enter the Teams Chat URL: ").strip()
    
    if not url:
        print("Error: URL cannot be empty.")
        return

    # Create output directory based on current timestamp
    timestamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    project_root = get_base_path()
    output_dir = os.path.join(project_root, "output", timestamp)
    
    try:
        scrape_teams_chat(url, output_dir)
        print("\nDone.")
    except Exception as e:
        print(f"\nAn error occurred: {e}")
        import traceback
        traceback.print_exc()

    input("\nPress Enter to exit...")

if __name__ == "__main__":
    main()
