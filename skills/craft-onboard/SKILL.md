---
name: craft-onboard
description: First-time setup of craft-home (tools, reference repo, first app fork and clone); use when the user is new or says "get started" or "set up".
---

# craft-onboard

1. Ask "What's your software engineering experience?" with exactly two options: "New to coding or junior" (`mode: guided`) and "Experienced engineer" (`mode: experienced`). Write the mode into `<craft-home>/AGENTS.local.md` (`<craft-home>` = the main checkout, AGENTS.md), never in a worktree.
2. Everyone: a short intro from `docs/artcraft.md`: what craft-home is (an agentic workflow: you do the work, the user steers), what ArtCraft and the Craft apps are, where the rules live (craft-contrib), and the Discord link. Experienced: 3-4 lines. Guided: a few more, in plain words.
3. Record `<craft-home>` for tools' worktrees: `mkdir -p ~/.config/craft-home && dirname "$(git rev-parse --path-format=absolute --git-common-dir)" > ~/.config/craft-home/root`, then `sh scripts/sync-skills.sh` (copies the skills to where agents load them). No confirmation needed.
4. Check `git --version`, `gh --version`, `gh auth status`, `git config user.name`, `git config user.email`.
5. For anything missing, say what and offer to install or configure it; do so only after the user agrees.
6. Clone the standards read-only (no fork, remote named `upstream`, no `origin`): `gh repo clone storytold/craft-contrib <craft-home>/repos/craft-contrib -- -o upstream`.
7. Ask which app. Guided: show the apps from `docs/apps.md`. Experienced: just ask, no list.
8. Look for the user's existing fork and use it; fork only if none exists, after confirmation. Then clone. All per `docs/workflow.md` §1.
9. Check its toolchain from its README/AGENTS.md (e.g. `cargo --version` for Rust); offer to install if missing.
10. Guided only: offer more `AGENTS.local.md` overrides (e.g. "I open PRs myself"), and tell the user: next, describe what you want to work on (runs `craft-lookup`).
