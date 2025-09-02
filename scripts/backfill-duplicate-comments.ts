#!/usr/bin/env bun

declare global {
  var process: {
    env: Record<string, string | undefined>;
  };
}

interface GitHubIssue {
  number: number;
  title: string;
  state: string;
  state_reason?: string;
  user: { id: number };
  created_at: string;
  closed_at?: string;
}

interface GitHubComment {
  id: number;
  body: string;
  created_at: string;
  user: { type: string; id: number };
}

async function githubRequest<T>(endpoint: string, token: string, method: string = 'GET', body?: any): Promise<T> {
  const response = await fetch(`https://api.github.com${endpoint}`, {
    method,
    headers: {
      Authorization: `Bearer ${token}`,
      Accept: "application/vnd.github.v3+json",
      "User-Agent": "backfill-duplicate-comments-script",
      ...(body && { "Content-Type": "application/json" }),
    },
    ...(body && { body: JSON.stringify(body) }),
  });

  if (!response.ok) {
    throw new Error(
      `GitHub API request failed: ${response.status} ${response.statusText}`
    );
  }

  return response.json();
}

async function triggerDedupeWorkflow(
  owner: string,
  repo: string,
  issueNumber: number,
  token: string,
  dryRun: boolean = true
): Promise<void> {
  if (dryRun) {
    console.log(`[DRY RUN] Would trigger dedupe workflow for issue #${issueNumber}`);
    return;
  }

  await githubRequest(
    `/repos/${owner}/${repo}/actions/workflows/claude-dedupe-issues.yml/dispatches`,
    token,
    'POST',
    {
      ref: 'main',
      inputs: {
        issue_number: issueNumber.toString()
      }
    }
  );
}

async function backfillDuplicateComments(): Promise<void> {
  console.log("[DEBUG] 重複コメントのバックフィル処理を開始");

  const token = process.env.GITHUB_TOKEN;
  if (!token) {
    throw new Error(`GITHUB_TOKEN environment variable is required

Usage:
  GITHUB_TOKEN=your_token bun run scripts/backfill-duplicate-comments.ts

Environment Variables:
  GITHUB_TOKEN - GitHub personal access token with repo and actions permissions (required)
  DRY_RUN - Set to "false" to actually trigger workflows (default: true for safety)
  MAX_ISSUE_NUMBER - Only process issues with numbers less than this value (default: 4050)`);
  }
  console.log("[DEBUG] GitHubトークンが見つかりました");

  const owner = "anthropics";
  const repo = "claude-code";
  const dryRun = process.env.DRY_RUN !== "false";
  const maxIssueNumber = parseInt(process.env.MAX_ISSUE_NUMBER || "4050", 10);
  const minIssueNumber = parseInt(process.env.MIN_ISSUE_NUMBER || "1", 10);
  
  console.log(`[DEBUG] リポジトリ: ${owner}/${repo}`);
  console.log(`[DEBUG] ドライランモード: ${dryRun}`);
  console.log(`[DEBUG] Issue番号 #${minIssueNumber} から #${maxIssueNumber} の間を確認中`);

  console.log(`[DEBUG] Issue番号 #${minIssueNumber} から #${maxIssueNumber} までを取得中...`);
  const allIssues: GitHubIssue[] = [];
  let page = 1;
  const perPage = 100;
  
  while (true) {
    const pageIssues: GitHubIssue[] = await githubRequest(
      `/repos/${owner}/${repo}/issues?state=all&per_page=${perPage}&page=${page}&sort=created&direction=desc`,
      token
    );
    
    if (pageIssues.length === 0) break;
    
    // 指定された範囲内のIssueのみをフィルタリング
    const filteredIssues = pageIssues.filter(issue => 
      issue.number >= minIssueNumber && issue.number < maxIssueNumber
    );
    allIssues.push(...filteredIssues);
    
    // このページの最古のIssueがまだ最小値より大きい場合は続行が必要
    // しかし最古のIssueが最小値未満の場合は停止可能
    const oldestIssueInPage = pageIssues[pageIssues.length - 1];
    if (oldestIssueInPage && oldestIssueInPage.number >= maxIssueNumber) {
      console.log(`[DEBUG] ページ #${page} の最古のIssueは #${oldestIssueInPage.number}、続行中...`);
    } else if (oldestIssueInPage && oldestIssueInPage.number < minIssueNumber) {
      console.log(`[DEBUG] ページ #${page} の最古のIssueは #${oldestIssueInPage.number}、最小値未満のため停止`);
      break;
    } else if (filteredIssues.length === 0 && pageIssues.length > 0) {
      console.log(`[DEBUG] ページ #${page} には範囲 #${minIssueNumber}-#${maxIssueNumber} 内のIssueがありません、続行中...`);
    }
    
    page++;
    
    // 無限ループを避けるための安全制限
    if (page > 200) {
      console.log("[DEBUG] ページ制限に到達、ページネーション停止");
      break;
    }
  }
  
  console.log(`[DEBUG] #${minIssueNumber} から #${maxIssueNumber} の間で ${allIssues.length} 件のIssueを発見`);

  let processedCount = 0;
  let candidateCount = 0;
  let triggeredCount = 0;

  for (const issue of allIssues) {
    processedCount++;
    console.log(
      `[DEBUG] Issue #${issue.number} を処理中 (${processedCount}/${allIssues.length}): ${issue.title}`
    );

    console.log(`[DEBUG] Issue #${issue.number} のコメントを取得中...`);
    const comments: GitHubComment[] = await githubRequest(
      `/repos/${owner}/${repo}/issues/${issue.number}/comments`,
      token
    );
    console.log(
      `[DEBUG] Issue #${issue.number} には ${comments.length} 件のコメントがあります`
    );

    // 既存の重複検出コメント（重複排除ボットからの）を検索
    const dupeDetectionComments = comments.filter(
      (comment) =>
        comment.body.includes("Found") &&
        comment.body.includes("possible duplicate") &&
        comment.user.type === "Bot"
    );

    console.log(
      `[DEBUG] Issue #${issue.number} には ${dupeDetectionComments.length} 件の重複検出コメントがあります`
    );

    // 既に重複検出コメントがある場合はスキップ
    if (dupeDetectionComments.length > 0) {
      console.log(
        `[DEBUG] Issue #${issue.number} には既に重複検出コメントがあります、スキップ`
      );
      continue;
    }

    candidateCount++;
    const issueUrl = `https://github.com/${owner}/${repo}/issues/${issue.number}`;
    
    try {
      console.log(
        `[INFO] ${dryRun ? '[ドライラン] ' : ''}Issue #${issue.number} の重複排除ワークフローをトリガー: ${issueUrl}`
      );
      await triggerDedupeWorkflow(owner, repo, issue.number, token, dryRun);
      
      if (!dryRun) {
        console.log(
          `[SUCCESS] Issue #${issue.number} の重複排除ワークフローが正常にトリガーされました`
        );
      }
      triggeredCount++;
    } catch (error) {
      console.error(
        `[ERROR] Issue #${issue.number} のワークフロートリガーに失敗: ${error}`
      );
    }

    // システムに過負荷をかけないよう、ワークフロートリガー間に遅延を追加
    await new Promise(resolve => setTimeout(resolve, 1000));
  }

  console.log(
    `[DEBUG] スクリプト完了。${processedCount} 件のIssueを処理し、重複コメントのない ${candidateCount} 件の候補を発見、${triggeredCount} 件のワークフローを${dryRun ? 'トリガー予定' : 'トリガー'}しました`
  );
}

backfillDuplicateComments().catch(console.error);

// モジュールとして扱う
export {};