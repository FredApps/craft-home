# ArtCraft

ArtCraft (github.com/storytold) is "an intentional crafting engine for artists, designers, and filmmakers" (repo `artcraft`, README tagline: "The IDE for artists").
The Craft apps are a suite of independent creative desktop and web applications written in Rust (PhotoCraft, WordCraft, EffectCraft, VectorCraft and others). Each works alone; they share libraries, tools and rules.
AI-assisted contributions, including coding agents, are welcome (craft-contrib README); RFC-0072 sets the rules that apply to them.
App list: `docs/apps.md`. Shared repos: `docs/shared.md`.

## Where things live

| Where | What |
| --- | --- |
| `repos/craft-contrib` (local reference clone after onboarding; upstream storytold/craft-contrib) | Rules and decisions, no app code. `rfcs/` holds decision documents; `standards/` holds the rules. Read it before contributing. |
| storytold/craft-conventions | Engineering defaults: language choice, Rust style guide, Craft IDs, secrets. |
| storytold/craft-wiki | Docs site for ArtCraft and the Craft apps, published at https://craft.wiki. |
| Discord | https://discord.gg/artcraft (linked from the artcraft README). |
| storytold/.github | Default community files (pull request template). |

## craft-contrib standards (`standards/`)

- `app-agents.md`: shared rules copied into every Craft repo's `AGENTS.md`
- `claims.md`: claiming issues, duplicate PRs
- `pull-requests.md`: PR shape, description, review
- `testing.md`: test rules
- `clean-room.md`: where knowledge, assets and fixtures may come from
- `licences.md`: licence allowlist, fonts, vendored code
- `accessibility.md`: full accessibility standard
- `time.md`: dates and calendar rules
- `naming.md`: rules for other companies' names
- `processes.md`: starting programs and elevating
- `releases.md`: release checklist for stable app releases
- `house-rules-core.md`, `house-rules-rust.md`, `house-rules-accessibility.md`: generated blocks still in some repos' `AGENTS.md` until they move to `app-agents.md`

## How decisions are made

- Decisions are RFCs: a PR adding `rfcs/NNNN-short-title.md` (the PR number is the RFC number), or an amendment editing an accepted RFC or standard. Process: `rfcs/0000-decision-process.md`.
- A maintainer sets a comment period (usually 3 days, 7 for big decisions); merge needs a maintainer who is not the author and no unresolved objection.
- Claiming an issue before working on it: `standards/claims.md` (RFC-0003).
- Detail lives in the craft-contrib README; do not rely on this summary for rules.
