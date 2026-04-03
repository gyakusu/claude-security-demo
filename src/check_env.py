"""
デモ用スクリプト: 環境変数が正しく設定されているかを確認する

使い方:
    # direnv を使う場合（cd するだけで自動ロード）
    cd /path/to/example
    python src/check_env.py

    # 手動で .env を読み込む場合
    export $(grep -v '^#' .env | xargs)
    python src/check_env.py
"""

import os


REQUIRED_KEYS = [
    "ANTHROPIC_API_KEY",
    "OPENAI_API_KEY",
    "DATABASE_URL",
    "SECRET_KEY",
]


def mask(value: str) -> str:
    """APIキーの末尾だけ表示してマスクする"""
    if len(value) <= 8:
        return "****"
    return f"****...{value[-6:]}"


def main() -> None:
    print("=" * 60)
    print("環境変数チェック (デモ用)")
    print("=" * 60)

    all_ok = True
    for key in REQUIRED_KEYS:
        value = os.environ.get(key)
        if value:
            print(f"  ✓ {key} = {mask(value)}")
        else:
            print(f"  ✗ {key} が設定されていません")
            all_ok = False

    print("=" * 60)
    if all_ok:
        print("すべての環境変数が設定されています。")
        print("（デモ用のダミーキーです。実際のAPIは呼び出せません）")
    else:
        print("未設定の環境変数があります。.env を確認してください。")
    print("=" * 60)


if __name__ == "__main__":
    main()
