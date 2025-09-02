# Issue管理システム

## GitHub ワークフロー

このリポジトリには、イシュー管理とユーザーエクスペリエンスを向上させる複数の自動化ワークフローが含まれています：

### イシュー管理ワークフロー

- **重複イシュー自動クローズ** (`auto-close-duplicates.yml`)
  - 非アクティブになってから3日後に重複イシューを自動的にクローズ
  - 毎日9:00 UTCに実行

- **重複コメントのバックフィル** (`backfill-duplicate-comments.yml`) 
  - 古いイシューに対して重複検出コメントをバックフィル
  - 設定可能なパラメータで手動実行のみ

- **Claudeイシュー重複排除** (`claude-dedupe-issues.yml`)
  - Claude Codeを使用して潜在的な重複イシューを自動検出しコメント
  - 新しいイシュー作成時と手動実行時にトリガー

- **Claudeイシュートリアージ** (`claude-issue-triage.yml`)
  - Claude Code分析を使用して新しいイシューに自動的にラベル付け
  - タイプ、優先度、技術領域によってイシューを分類

### インタラクティブワークフロー

- **Claude Code** (`claude.yml`)
  - インタラクティブなClaude Codeセッションのメインワークフロー
  - イシュー、コメント、PRレビューで@claudeがメンションされたときにトリガー

### メンテナンスワークフロー

- **古いイシューのロック** (`lock-closed-issues.yml`)
  - 非アクティブになってから7日後にクローズされたイシューをロック
  - 毎日14:00 UTC（太平洋時間8:00 AM）に実行

- **Statsigへのイシューイベントログ** (`log-issue-events.yml`)
  - 分析用にイシューの作成とクローズイベントをログ
  - リポジトリのアクティビティとユーザーエンゲージメントを追跡

## React + Vite + TailwindCSS 開発環境

このDevContainerは、React + TypeScript + Vite + TailwindCSSの開発環境も提供します。

### クイックスタート

1. **DevContainerを開く**
   - VSCodeでこのプロジェクトを開き、「Reopen in Container」を選択

2. **Reactプロジェクトを作成**
   ```bash
   ./.devcontainer/setup-react-project.sh my-react-app
   ```

3. **開発を開始**
   ```bash
   cd my-react-app
   npm run dev
   ```

### 含まれる機能

- **React 18** + **TypeScript**
- **Vite** - 高速ビルドツール
- **TailwindCSS** - ユーティリティファーストCSS
- **ESLint + Prettier** - コード品質とフォーマット
- **TailwindCSS IntelliSense** - VSCode拡張機能
- **Claude Code統合** - AI駆動の開発支援

### 開発サーバー

- **URL**: http://localhost:5173
- **自動リロード**: ファイル変更時に自動更新
- **ホットリロード**: React Fast Refresh対応
