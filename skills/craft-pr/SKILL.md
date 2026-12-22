---
name: craft-pr
description: Run checks, draft and open the pull request; use when the branch is ready and the user wants to submit it.
---

# craft-pr

1. Read `<craft-home>/work/<task>/TASK.md`.
2. In the worktree from TASK.md `worktrees:` (TASK.md and `notes/` are always under `<craft-home>/work/<task>/`) run only the scoped checks for the changed crates (AGENTS.md rule 7: `fmt -p <crate> -- --check`, `clippy -p <crate>`, `test -p <crate>` through `<craft-home>/scripts/cargo.sh`; never CI, even if the repo suggests it). The `fmt` check never rewrites files.
3. Report failures as they are and stop if any fail. Formatting drift is a failure: list the files. Fix it with an explicit rewrite (`<craft-home>/scripts/cargo.sh fmt -p <crate>`), commit that alone (`chore: rustfmt <crate>`), and rerun the checks.
4. Refresh the standards as in `craft-lookup` step 4, then read `<craft-home>/repos/craft-contrib/standards/pull-requests.md` and the repo's `.github/pull_request_template.md` if it exists (test for it first, don't error); draft title and body following them. The body's Verification lists each check that ran, with its scope and result, and each check the standards' `## This repository` lists for that repo that did not run (CI, workspace-wide, anything skipped under rule 7) as `not run`, with the reason. Never list an unrun check as passed.
5. Before the confirmation, in the worktree:
   - `git -C <worktree> remote get-url origin`: keep the literal value. Stop, and do not ask to push, if it is `storytold/*` or not the user's fork (`<user>/<fork>` from `workflow.md` §1; `<user>` = `gh api user --jq .login`).
   - `git -C <worktree> status --short`: show it. Uncommitted files are not in the PR; say so.
   - `git -C <worktree> log --oneline upstream/main..HEAD` and `git -C <worktree> diff --stat upstream/main...HEAD`: show both.
   - Stop on anything secret-looking (`.env`, keys, tokens, credentials), logs, screenshots, scratch files or unrelated changes. Ask the user what to do.
6. Show the user the plan: branch, commits, the status and diff stat from step 5, title, body, and: "Will push `<branch>` to `<origin URL>` and open a PR on `storytold/<repo>` (`--head <user>:<branch>`), ready for review (not a draft)." Nothing public has happened yet; never claim it has. Ask once.
7. Only after confirmation, first repeat craft-lookup step 4's claim checks for TASK.md `issue:` (skip if `none`); on any check error, stop and show it, and don't push or open the PR. Ignore the user's own claims (by their exact login) and PRs already in TASK.md `prs:`. For each other claim (claims.md "Live claims" point 2: the earlier valid claim wins; we treat a claim made while another was live as not valid): stop, report it and let the user choose (wait, ask on the issue, or go ahead with a stated reason per "Live claims" point 3) if it is older than the user's `claim:` and was live then, if `claim:` is `none` and it is live, or if the user's claim had expired (claims.md "Before you start" point 4) before it appeared. Otherwise report it, link it in the PR body, show the changed body and ask again. Then, in one step: push per `<craft-home>/docs/workflow.md` §3, then `gh pr create --repo storytold/<repo> --head <user>:<branch> --title "<title>" --body-file <craft-home>/work/<task>/notes/pr-body.md` (save the body there first; no `--draft`). If `AGENTS.local.md` says the user opens PRs themselves, push after confirmation and give `https://github.com/storytold/<repo>/compare/main...<user>:<branch>` plus the draft instead.
8. Report only what actually happened, verified (`git ls-remote origin <branch>`, the URL `gh pr create` printed).
9. In TASK.md: re-read it, then add the PR URL to `prs:`, set status `pr-open`, update `## Next`; change nothing else (AGENTS.md rule 5). Guided: suggest `craft-share` once the PR is open. Experienced: end with the PR link only.
