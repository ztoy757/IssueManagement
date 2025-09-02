# Issue 管理システム

Issue で管理されている障害、脆弱性、問い合わせを一元管理するためのシステム

## GitHub ワークフロー

このリポジトリには、イシュー管理とユーザーエクスペリエンスを向上させる複数の自動化ワークフローが含まれています：

### イシュー管理ワークフロー

- **重複イシュー自動クローズ** (`auto-close-duplicates.yml`)
  - 非アクティブになってから 3 日後に重複イシューを自動的にクローズ
  - 毎日 9:00 UTC に実行

- **重複コメントのバックフィル** (`backfill-duplicate-comments.yml`)
  - 古いイシューに対して重複検出コメントをバックフィル
  - 設定可能なパラメータで手動実行のみ

- **Claude イシュー重複排除** (`claude-dedupe-issues.yml`)
  - Claude Code を使用して潜在的な重複イシューを自動検出しコメント
  - 新しいイシュー作成時と手動実行時にトリガー

- **Claude イシュートリアージ** (`claude-issue-triage.yml`)
  - Claude Code 分析を使用して新しいイシューに自動的にラベル付け
  - タイプ、優先度、技術領域によってイシューを分類

### インタラクティブワークフロー

- **Claude Code** (`claude.yml`)
  - インタラクティブな Claude Code セッションのメインワークフロー
  - イシュー、コメント、PR レビューで@claude がメンションされたときにトリガー

## React + Vite + TailwindCSS 開発環境

この DevContainer は、React + TypeScript + Vite + TailwindCSS の開発環境を提供し、`issue-manage-app` プロジェクトが含まれています。

### 既存プロジェクトの起動

```bash
cd issue-manage-app
npm run dev
```

### 含まれる機能

- **React 19** + **TypeScript**
- **Vite** - 高速ビルドツール
- **TailwindCSS** - ユーティリティファースト CSS
- **ESLint** - コード品質チェック
- **Claude Code 統合** - AI 駆動の開発支援

### 開発サーバー

- **URL**: http://localhost:5173
- **外部アクセス対応**: DevContainer環境で外部からアクセス可能
- **自動リロード**: ファイル変更時に自動更新
- **ホットリロード**: React Fast Refresh 対応
