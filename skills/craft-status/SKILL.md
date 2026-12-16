---
name: craft-status
description: Show all tasks with branch, PR and next-step state, and offer cleanup; use anytime, at session start, or when the user wants to resume work.
---

# craft-status

1. List `work/*/TASK.md`; if none, say so and suggest `craft-lookup`.
2. For each, read only the frontmatter and `## Next`.
3. For each worktree run `git -C work/<task>/<repo> status -sb` (branch, ahead/behind, dirty).
4. For each URL in `prs:` run `gh pr view <url> --json state,reviewDecision,statusCheckRollup` and summarize; if checks fail or comments are unresolved, point to `craft-review`.
5. Print one compact table: task, status, repos, PR state, next.
6. For tasks whose PRs are merged or closed, offer cleanup per `docs/workflow.md` §5; run it only after confirmation.
7. Let the user pick a task to continue; then read that TASK.md fully.
