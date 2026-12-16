# craft-home

An agentic workflow for contributing to ArtCraft (https://github.com/storytold).

## Requirements

- git
- GitHub CLI (`gh`), signed in
- A coding agent (Claude Code, Codex, or any agent that reads `AGENTS.md` and `.agents/skills`)

The onboarding skill checks these for you.

## Get started

```sh
# SSH
git clone git@github.com:nazar-gavrylyk/craft-home.git && cd craft-home
# HTTPS
git clone https://github.com/nazar-gavrylyk/craft-home.git && cd craft-home
```

Open your agent in that folder and run `/craft-onboard` (or ask it to "onboard me"). If you already forked Craft repos, onboarding reuses your forks.

## Skills

1. `craft-onboard`: one-time setup of your forks and local clones.
2. `craft-lookup`: before new work, checks for duplicates and existing claims, then creates the task.
3. `craft-start`: sets up the worktree and starts the work.
4. `craft-pr`: when the branch is ready, prepares the PR for your confirmation.
5. `craft-share`: when PRs are ready for review, writes the message for Discord #dev-testing.
6. `craft-review`: when a PR has CI results or review comments, proposes fixes and replies.
7. `craft-status`: lists your tasks and their state, any time.

## How it works

- Your forks are cloned into `repos/` and never edited.
- Each task gets `work/<task>/` with its own git worktree(s) and a `TASK.md`, so any new session can pick up where the last one stopped.
- Nothing public (fork, comment, push, PR) happens without your confirmation.
- `AGENTS.local.md` (gitignored) holds your mode (`guided` or `experienced`, asked at onboarding) and personal overrides.

Status: early MVP, a personal project, not an official storytold repo.
