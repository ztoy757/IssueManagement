---
allowed-tools: Bash(git checkout --branch:*), Bash(git add:*), Bash(git status:*), Bash(git push:*), Bash(git commit:*), Bash(gh pr create:*)
description: コミット、プッシュ、PR作成
---

## コンテキスト

- 現在のgitステータス: !`git status`
- 現在のgit差分（ステージ済み・未ステージ変更）: !`git diff HEAD`
- 現在のブランチ: !`git branch --show-current`

## あなたのタスク

上記の変更に基づいて：
1. mainブランチにいる場合は新しいブランチを作成
2. 適切なメッセージで単一のコミットを作成
3. ブランチをoriginにプッシュ
4. `gh pr create`を使用してプルリクエストを作成
5. 単一のレスポンスで複数のツールを呼び出すことができます。上記のすべてを単一のメッセージで実行する必要があります。他のツールを使用したり、他の作業を行ったりしないでください。これらのツール呼び出し以外のテキストやメッセージは送信しないでください。
