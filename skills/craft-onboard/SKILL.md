---
name: craft-onboard
description: First-time setup of craft-home (tools, reference repo, first app fork and clone); use when the user is new or says "get started" or "set up".
---

# craft-onboard

1. Explain in 2 sentences: craft-home is an agent-first workspace where you do the work and the user steers; then explain ArtCraft from `docs/artcraft.md`.
2. Check `git --version`, `gh --version`, `gh auth status`, `git config user.name`, `git config user.email`.
3. For anything missing, tell the user and offer to install or configure it; do so only after they agree.
4. Clone the standards read-only (no fork): `gh repo clone storytold/craft-contrib repos/craft-contrib`.
5. Show the apps from `docs/apps.md` and ask which one the user wants.
6. Look for the user's existing fork and use it; fork only if none exists, after confirmation. Then clone. All per `docs/workflow.md` §1.
7. Check its toolchain from its README/AGENTS.md (e.g. `cargo --version` for Rust); offer to install if missing.
8. Offer to create `AGENTS.local.md` for personal overrides (e.g. "I open PRs myself").
9. Tell the user: next, describe what you want to work on (runs `craft-lookup`).
