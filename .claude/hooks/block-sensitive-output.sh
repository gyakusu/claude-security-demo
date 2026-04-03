#!/usr/bin/env bash
# ==============================================================
# PreToolUse Hook: 機密データの標準出力への漏洩を防止する
#
# このスクリプトは Claude Code の PreToolUse フックとして動作し、
# Bash ツール経由で実行されるコマンドに機密データを出力する
# パターンが含まれていないかチェックする。
#
# 設定方法: .claude/settings.json の hooks セクションに登録
# ==============================================================

# フックは stdin から JSON を受け取る
INPUT=$(cat)

# Bash ツールの実行コマンドを取得
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // empty')

if [ -z "$COMMAND" ]; then
  exit 0
fi

# --- 危険なパターンの検出 ---

# data/sensitive 配下のファイルを直接出力するコマンド
if echo "$COMMAND" | grep -qE '(cat|head|tail|less|more|bat)\s+.*sensitive'; then
  echo "BLOCK: data/sensitive/ 配下のファイルを直接出力するコマンドはブロックされました。"
  echo "代わりにスクリプトを作成し、別ターミナルで実行してください。"
  exit 2
fi

# pandas等で機密データを標準出力に表示するパターン
if echo "$COMMAND" | grep -qE '(print\s*\(.*df|df\.(head|tail|sample|to_string)|print\s*\(.*\.read_csv)'; then
  echo "BLOCK: 機密データを標準出力に表示する可能性のあるコマンドが検出されました。"
  echo "結果は output/ ディレクトリにファイル出力してください。"
  exit 2
fi

# .env ファイルの内容を出力するコマンド
if echo "$COMMAND" | grep -qE '(cat|head|tail|less|more)\s+\.env'; then
  echo "BLOCK: .env ファイルの内容を出力するコマンドはブロックされました。"
  exit 2
fi

# 問題なければ許可
exit 0
