---
name: craft-update
description: Update craft-home itself from origin/main with the user's OK; use when update-check.sh announced an update and the user said yes, or the user asks to update craft-home.
---

# craft-update

1. Work in `<craft-home>` (AGENTS.md: the path in `~/.config/craft-home/root`). If `<craft-home>/scripts/update-check.sh` doesn't exist, stop: that is not craft-home.
2. If `git branch --show-current` is not `main`, stop: say the checkout is on another branch and updates apply to `main` only. Run `git fetch -q origin main`. If `git rev-list --count HEAD..origin/main` is 0, say craft-home is up to date and stop.
3. Read `git log --format=%s HEAD..origin/main` and `git diff --stat HEAD...origin/main`. Summarize in simple words, no commit hashes: a few bullets grouped by what changes for the user. If it changes `.claude/`, `<craft-home>/scripts/`, `AGENTS.md` or `CLAUDE.md` (what runs at session start and how you behave), name those files and show their full diff (`git diff HEAD...origin/main -- .claude scripts AGENTS.md CLAUDE.md`), in every mode. Ask once: "Apply this update?"
4. If yes: note `git rev-parse HEAD`, then `git pull --ff-only origin main`, then `sh <craft-home>/scripts/sync-skills.sh`. If the pull fails (local changes to tracked files, or a diverged branch), stop, explain what blocks it, and offer `<craft-home>/scripts/update-check.sh --decline` so it isn't announced again. Never stash, reset, or force without the user's explicit OK.
5. Run `git diff --name-only <old HEAD> HEAD`. If any path is `AGENTS.md`, `CLAUDE.md`, or under `<craft-home>/skills/` or `.claude/`, tell the user to reopen the agent session so the changes load. Otherwise say it is applied and no restart is needed.
6. If no at step 3: run `<craft-home>/scripts/update-check.sh --decline` from the main checkout so it is not announced again until newer changes arrive.
7. Experienced: terse, results only. Guided: a bit more explanation (see AGENTS.md Mode).
