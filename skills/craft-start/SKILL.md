---
name: craft-start
description: Create the task worktree and begin the work; use after craft-lookup, when the user says to start or continue building a task.
---

# craft-start

1. Read `work/<task>/TASK.md`; if missing, run `craft-lookup` first.
2. Ensure `repos/<repo>` exists; else find the existing fork (or fork) and clone per `docs/workflow.md` §1.
3. Fast-forward `main` to `upstream/main` and create the worktree per `docs/workflow.md` §2.
4. Read the repo's README, AGENTS.md, CONTRIBUTING.md, ROADMAP.md (whichever exist).
5. In TASK.md: set status `in-progress`, add the repo to `repos:`, write the plan into `## Next`.
6. Do the work in `work/<task>/<repo>` only, never in `repos/`.
7. Update TASK.md after every step (AGENTS.md rule 5).
8. When the work is done: guided, tell the user next is `craft-pr`; experienced, go straight into `craft-pr`.
