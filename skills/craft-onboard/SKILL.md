---
name: craft-onboard
description: First-time setup of craft-home (tools, reference repo, first app fork and clone); use when the user is new or says "get started" or "set up".
---

# craft-onboard

1. Ask about software engineering experience (not ArtCraft experience), with three options: "New to coding / vibe coding", "Junior developer", "Experienced engineer". The first two mean `mode: guided`, the third `mode: experienced`. Write it into `AGENTS.local.md` (create it).
2. Guided only: explain in 2 sentences that craft-home is an agent-first workspace where you do the work and the user steers, then explain ArtCraft from `docs/artcraft.md`.
3. Check `git --version`, `gh --version`, `gh auth status`, `git config user.name`, `git config user.email`.
4. For anything missing, say what and offer to install or configure it; do so only after the user agrees.
5. Clone the standards read-only (no fork): `gh repo clone storytold/craft-contrib repos/craft-contrib`.
6. Ask which app. Guided: show the apps from `docs/apps.md`. Experienced: just ask, no list.
7. Look for the user's existing fork and use it; fork only if none exists, after confirmation. Then clone. All per `docs/workflow.md` §1.
8. Check its toolchain from its README/AGENTS.md (e.g. `cargo --version` for Rust); offer to install if missing.
9. Guided only: offer more `AGENTS.local.md` overrides (e.g. "I open PRs myself"), and tell the user: next, describe what you want to work on (runs `craft-lookup`).
