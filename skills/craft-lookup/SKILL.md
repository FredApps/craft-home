---
name: craft-lookup
description: Check for duplicates, existing claims and shared code, then create the task; use before any new work, when the user describes what they want to do.
---

# craft-lookup

1. Get the topic and target repo from the user.
2. Check `<craft-home>/work/` for an existing task on the same topic (AGENTS.md rule 4); if found, continue it instead.
3. Search open and closed (a closed one may mean already done or declined, per the standards): `gh search issues --owner storytold "<terms>" --json repository,number,state,title`, the same with `gh search prs`, and recent commits with `gh search commits --owner storytold "<terms>"`; try a few terms. An empty result is normal. If a search fails (stderr shows an auth, rate-limit or network error), stop and show the error; never report it as no duplicates or no claims.
4. Refresh the standards: `git -C <craft-home>/repos/craft-contrib pull --ff-only -q upstream main || true` (older setups named its storytold remote `origin`: if `git -C <craft-home>/repos/craft-contrib remote` shows `origin` only, run `git -C <craft-home>/repos/craft-contrib remote rename origin upstream` first). For matching issues, read `<craft-home>/repos/craft-contrib/standards/claims.md` and check their claims.
5. Do the shared-code check per `<craft-home>/docs/shared-code.md`.
6. Report: duplicates, claims, shared-code finding, and a recommendation (go / join existing / pick another).
7. If go: pick `<task>`, a short lowercase kebab-case name (`a-z`, `0-9`, `-`; e.g. `brush-smoothing`), since it becomes a folder and branch name. Create `<craft-home>/work/<task>/TASK.md` from the template in AGENTS.md with status `lookup` and the findings.
8. If the standards want a claim comment: draft it, show it, post with `gh issue comment` only after confirmation, record the link in `claim:`.
9. Only if the recommendation was go and the task exists: guided, tell the user next is `craft-start`; experienced, go straight into `craft-start`. Otherwise wait for the user's choice.
