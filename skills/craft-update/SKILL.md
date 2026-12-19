---
name: craft-update
description: Update craft-home itself from origin/main with the user's OK; use when update-check.sh announced an update and the user said yes, or the user asks to update craft-home.
---

# craft-update

1. Work in the main craft-home checkout: if the current folder is a linked worktree, use `dirname "$(git rev-parse --path-format=absolute --git-common-dir)"`, or the path in `~/.config/craft-home/root`.
2. If `git branch --show-current` is not `main`, stop: say the checkout is on another branch and updates apply to `main` only. Run `git fetch -q origin main`. If `git rev-list --count HEAD..origin/main` is 0, say craft-home is up to date and stop.
3. Read `git log --format=%s HEAD..origin/main` and `git diff --stat HEAD...origin/main`. Summarize in simple words, no commit hashes: a few bullets grouped by what changes for the user. Ask once: "Apply this update?"
4. If yes: note `git rev-parse HEAD`, then `git pull --ff-only origin main`, then `sh scripts/sync-skills.sh`. If the pull fails (local changes to tracked files, or a diverged branch), stop, explain what blocks it, and offer `scripts/update-check.sh --decline` so it isn't announced again. Never stash, reset, or force without the user's explicit OK.
5. Run `git diff --name-only <old HEAD> HEAD`. If any path is `AGENTS.md`, `CLAUDE.md`, or under `skills/` or `.claude/`, tell the user to reopen the agent session so the changes load. Otherwise say it is applied and no restart is needed.
6. If no at step 3: run `scripts/update-check.sh --decline` from the main checkout so it is not announced again until newer changes arrive.
7. Experienced: terse, results only. Guided: a bit more explanation (see AGENTS.md Mode).
