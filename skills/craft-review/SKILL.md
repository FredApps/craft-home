---
name: craft-review
description: Follow up on an open PR's CI results and review comments; use when the user asks about a PR's state, CI, reviews or comments, or when craft-status shows failing checks or comments.
---

# craft-review

1. Pick the PR: from the argument, else `prs:` in `<craft-home>/work/<task>/TASK.md` (ask if several are open). Work in the path from its `worktrees:`.
2. CI: `gh pr checks <url> --json name,bucket,link,workflow || true`. If it reports no checks, or nothing is running or pending on a fork PR, a maintainer must approve the run; say so and skip CI. For each `fail` bucket, take the run id from `link` (`.../runs/<run-id>/job/<job-id>`), read `gh run view <run-id> --repo storytold/<repo> --log-failed`, find the cause, and check main: `gh run list --repo storytold/<repo> --branch main --workflow <workflow> -L 3 --json conclusion,url`. Classify: caused by this PR / already failing on main / flaky or infra.
3. Reviews, from anyone (bots, maintainers, contributors), skipping resolved or outdated threads and the user's own comments:
   - `gh pr view <url> --json comments,reviews` (conversation and review bodies)
   - `gh api --paginate repos/storytold/<repo>/pulls/<n>/comments` (inline comments)
   - `gh api graphql -f query='query($o:String!,$r:String!,$n:Int!){repository(owner:$o,name:$r){pullRequest(number:$n){reviewThreads(first:100){totalCount nodes{isResolved isOutdated comments(first:20){totalCount nodes{author{login} body path line url}}}}}}}' -f o=storytold -f r=<repo> -F n=<n>` (unresolved threads; if a `totalCount` is above 100 threads or 20 comments, say only the first ones were read)
4. Classify each item: fix request / question / nit / bot suggestion / not applicable. Propose a code change for a fix, nit or valid bot suggestion, or a draft reply for a question, not-applicable item or declined suggestion (one-line reason). For CI, propose a fix only when caused by this PR; otherwise draft a short PR comment.
5. Report one numbered list, CI first then comments, each with its proposal. Then stop: the user controls the review. Never start fixing or replying on your own, in any mode.
6. Only for the items the user picks: apply the code changes in the worktree, run the scoped checks (AGENTS.md rule 7), commit, and show the diff.
7. Public actions need the user's confirmation (AGENTS.md rule 1); show each reply text before posting: push per `<craft-home>/docs/workflow.md` §3 (no force-push on an open PR), then post replies with `gh pr comment <url> --body-file <file>`, or in a thread with `gh api repos/storytold/<repo>/pulls/<n>/comments/<id>/replies -F body=@<file>` (reply text saved in a file first, so quotes and newlines survive). Never resolve threads for reviewers. Report only what actually happened.
8. Update TASK.md (`## Done`, `## Next`; re-read first, AGENTS.md rule 5). Guided: say what is left. Experienced: results only.
