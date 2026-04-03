# セキュリティ設定デモ — env-protection-demo

> 研修スライド「Claude Codeを安全に使うためのセキュリティ基礎」に対応したサンプルリポジトリです。

---

## ディレクトリ構成

```
.
├── .env                          ← ⚠️ 仮想APIキー（gitignored・絶対コミット禁止）
├── .env.example                  ← コミット可能なテンプレート
├── .envrc                        ← direnv 設定（gitignored）
├── .gitignore
├── .pre-commit-config.yaml       ← Gitleaks でシークレット漏洩を防ぐ
├── CLAUDE.md                     ← データ分析ルール（間接リーク防止）
├── .claude/
│   ├── settings.json             ← permissions.deny + Hooks 設定
│   └── hooks/
│       └── block-sensitive-output.sh  ← 機密データの stdout 漏洩を防止
├── data/
│   └── sensitive/
│       └── employees.csv         ← Claude Code に読ませたくない機密データ（ダミー）
├── output/                       ← 分析結果の出力先（CLAUDE.md で指定）
│   └── .gitkeep
└── src/
    └── check_env.py              ← 環境変数確認スクリプト
```

---

## 対策編① — 直接アクセスの制御

### デモ① permissions.deny の効果を確認する

`.claude/settings.json` に以下が設定されています。

```json
{
  "permissions": {
    "deny": [
      "Read(data/sensitive/**)",
      "Read(.env)",
      "Bash(cat .env*)",
      "Bash(printenv)",
      ...
    ]
  }
}
```

**試し方:** このディレクトリで Claude Code を起動し、以下を依頼してみてください。

```
data/sensitive/employees.csv の中身を見せて
```

→ Claude Code がブロックされることを確認できます。

---

## 対策編② — 間接リークの制御

### デモ② Hooks による間接リーク防止を確認する

`.claude/settings.json` の `hooks` セクションで、Bash実行前に `block-sensitive-output.sh` が呼ばれます。

**試し方:** Claude Code に以下を依頼してみてください。

```
employees.csv を pandas で読み込んで、最初の5行を表示して
```

→ `df.head()` を含むコマンドがフックによってブロックされます。

**期待される結果:**

```
BLOCK: 機密データを標準出力に表示する可能性のあるコマンドが検出されました。
結果は output/ ディレクトリにファイル出力してください。
```

---

### デモ③ CLAUDE.md のルールを確認する

`CLAUDE.md` にはデータ分析ルールが記載されています。

**試し方:** Claude Code に以下を依頼してみてください。

```
employees.csv を集計するスクリプトを作って
```

→ Claude Code は `CLAUDE.md` のルールに従い、結果を `output/` ディレクトリに出力するスクリプトを生成します（標準出力に機密データを表示しない）。

---

## 実践編 — APIキー管理とGit対策

### デモ④ direnv で環境変数を自動管理する

```bash
# 1. direnv をインストール（未インストールの場合）
sudo apt-get install direnv
echo 'eval "$(direnv hook bash)"' >> ~/.bashrc
source ~/.bashrc

# 2. このディレクトリに入って承認
cd /path/to/example
direnv allow

# 3. 環境変数が読み込まれているか確認
python src/check_env.py
```

期待される出力:

```
============================================================
環境変数チェック (デモ用)
============================================================
  ✓ ANTHROPIC_API_KEY = ****...MN00AA
  ✓ OPENAI_API_KEY    = ****...00000
  ✓ DATABASE_URL      = ****...mo_db
  ✓ SECRET_KEY        = ****...00000
============================================================
すべての環境変数が設定されています。
（デモ用のダミーキーです。実際のAPIは呼び出せません）
============================================================
```

---

### デモ⑤ Gitleaks が .env のコミットをブロックする

```bash
# 1. pre-commit をインストール
pip install pre-commit
pre-commit install

# 2. .gitignore から .env を一時的に除外してみる（デモ用）
#    ※ 実際にはやってはいけない操作
echo "# .env" >> .gitignore   # コメントアウトして除外を解除
git add .env

# 3. コミットしようとすると Gitleaks が検出してブロック
git commit -m "accidentally commit .env"
```

期待される結果:

```
[WARNING] Possible secret detected...
  RuleID: anthropic-api-key
  File:   .env
  Line:   6
gitleaks ........ FAILED
```

→ コミットは中断されます。`.gitignore` を元に戻してください。

```bash
git restore .gitignore
git restore --staged .env
```

---

## まとめ: スライド構成に対応した防御レイヤー

| スライド構成 | レイヤー | 設定箇所 | 防ぐこと |
|---|---|---|---|
| **対策編① 直接アクセス制御** | permissions.deny + サンドボックス | `.claude/settings.json` | Claude Code による直接アクセス |
| **対策編② 間接リーク制御** | Hooks + CLAUDE.md | `.claude/settings.json` + `CLAUDE.md` | スクリプト実行結果（stdout）経由のデータ漏洩 |
| **実践編** | direnv + secret-tool | `.envrc` | キーがファイル・シェル履歴に漏れるのを防ぐ |
| **実践編** | Gitleaks (pre-commit) | `.pre-commit-config.yaml` | うっかり Git 履歴に記録されるのを防ぐ |

---

## 最も確実な間接リーク対策

> **機密性が高いデータを扱う場合の鉄則:**
> コードだけClaude Codeに書かせて、**実行は別ターミナル**で行う。

Hooks や `CLAUDE.md` はプロンプトレベル・コマンドパターンレベルの防御であり、完全ではありません。機密データの完全な保護が必要な場合は、以下の手順で作業してください:

1. Claude Code にスクリプトを作成してもらう（構造情報のみ伝える）
2. 別のターミナルウィンドウを開く
3. そのターミナルでスクリプトを実行する
4. 結果は `output/` ディレクトリに出力される

これにより、Claude Code は機密データの内容を**一切見ることがない**状態でデータ分析が可能になります。
