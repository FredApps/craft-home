---
name: craft-pr
description: Run checks, draft and open the pull request; use when the branch is ready and the user wants to submit it.
---

# craft-pr

1. Read `work/<task>/TASK.md`.
2. In the worktree run only the scoped checks (AGENTS.md rule 7) from the repo's AGENTS.md/CONTRIBUTING.md.
3. Report failures as they are and stop if any fail.
4. Read `repos/craft-contrib/standards/pull-requests.md` and the repo's `.github/pull_request_template.md` if it exists (test for it first, don't error); draft title and body following them.
5. Show the user: branch, commits, title, body.
6. After confirmation, push per `docs/workflow.md` §3.
7. Open it: `gh pr create --repo storytold/<repo> --head <user>:<branch> --title "<title>" --body-file work/<task>/notes/pr-body.md` (save the body there first).
8. If `AGENTS.local.md` says the user opens PRs themselves, instead give `https://github.com/storytold/<repo>/compare/main...<user>:<branch>` plus the draft.
9. In TASK.md: add the PR URL to `prs:`, set status `pr-open`, update `## Next`. Experienced: end with the PR link only.
