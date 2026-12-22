---
name: craft-lookup
description: Check for duplicates, existing claims and shared code, then create the task; use before any new work, when the user describes what they want to do.
---

# craft-lookup

1. Get the topic and target repo from the user.
2. Check `<craft-home>/work/` for an existing task on the same topic (AGENTS.md rule 4); if found, continue it instead.
3. Search open and closed (a closed one may mean already done or declined, per the standards): `gh search issues --owner storytold "<terms>" --limit 100 --json repository,number,state,title`, the same with `gh search prs --limit 100`, and recent commits with `gh search commits --owner storytold "<terms>" --limit 100`; try a few terms. An empty result is normal. If a search fails (stderr shows an auth, rate-limit or network error), stop and show the error; never report it as no duplicates or no claims. If a search returns 100 results, say the list may be truncated and narrow the terms.
4. Refresh the standards: `git -C <craft-home>/repos/craft-contrib pull --ff-only -q upstream main || true` (older setups named its storytold remote `origin`: if `git -C <craft-home>/repos/craft-contrib remote` shows `origin` only, run `git -C <craft-home>/repos/craft-contrib remote rename origin upstream` first). Read `<craft-home>/repos/craft-contrib/standards/claims.md` for the claim rules.
   For each matching issue `#N` in `<repo>`:
   - Read comments, all pages: `gh api --paginate repos/storytold/<repo>/issues/<N>/comments --jq '.[] | {user: .user.login, created_at, html_url, body}'`. Claims live in comments.
   - Find PRs for `#N`, open and closed: `gh search prs --repo storytold/<repo> "#<N>" --state open --limit 100 --json number,state,title,url,updatedAt` and the same with `--state closed`.
   - Apply the liveness rule from claims.md. A claim is live if any holds: an open PR for `#N`; a claim comment under 24 hours old; visible progress (a linked PR, a pushed branch, a progress comment).
   - Live claim: recommend joining it; do not start the same work.
   - Expired claim (no live signal): report it with its comment link. Take over only per claims.md takeover rules, and only if the user decides.
5. Do the shared-code check per `<craft-home>/docs/shared-code.md`.
6. Report: duplicates, claims (live or expired, with links), truncation if any, shared-code finding, and a recommendation (go / join existing / pick another).
7. If go: pick `<task>`, a short lowercase kebab-case name (`a-z`, `0-9`, `-`; e.g. `brush-smoothing`), since it becomes a folder and branch name. If `<craft-home>/work/<task>/` or its `TASK.md` already exists, never overwrite it: continue that task, or pick another name, and tell the user which. Otherwise create `<craft-home>/work/<task>/TASK.md` from the template in AGENTS.md with status `lookup` and the findings.
8. If the standards want a claim comment: draft it, show it, post with `gh issue comment` only after confirmation, record the link in `claim:`. Right before posting, repeat step 4's claim check for that issue; if a live claim or open PR for `#N` now exists, do not post: report it and wait for the user's choice.
9. Only if the recommendation was go, the task exists, and the claim is settled (the claim link is recorded in `claim:`, or the standards don't require one, or the user confirmed none is needed and it is noted in `## Decisions`): guided, tell the user next is `craft-start`; experienced, go straight into `craft-start`. If the claim is required but declined or not posted, stop and report; do not hand off. Otherwise wait for the user's choice.
