# Workflow: forks, worktrees, branches

Paths are relative to `<craft-home>`, the path in `~/.config/craft-home/root` (AGENTS.md). `<type>` is one of: feat, fix, docs, refactor, test, chore.
Branch = `<type>/<task>`. Worktree = `work/<task>/<repo>`. Confirm public actions with the user first (AGENTS.md rule 1).

## 1. Fork and clone

Most users already have forks. Always look for one before forking; it may have a different name.

```sh
gh api user --jq .login                          # <user>
gh repo list <user> --fork --limit 1000 --json name,parent \
  --jq '.[] | select(.parent.owner.login=="storytold" and .parent.name=="<repo>") | .name'   # <fork>
```

- Found: use it. No new fork.
- Not found: confirm with the user (rule 1), then `gh repo fork storytold/<repo> --clone=false`; `<fork>` = `<repo>`.

```sh
gh repo clone <user>/<fork> repos/<repo>
git -C repos/<repo> remote -v
```

- `gh repo clone` of a fork adds the parent as `upstream` (`gh repo clone --help`).
- Expected `remote -v`: `origin` = `<user>/<fork>`, `upstream` = `storytold/<repo>`.
- If `origin` points at `storytold/*`: stop and tell the user.
- Make local `main` track `upstream/main`, then fast-forward it (§2); fetch first: `git -C repos/<repo> fetch upstream && git -C repos/<repo> branch -u upstream/main main`
- `repos/craft-contrib` is a read-only copy of the rules, cloned at onboarding with only an `upstream` remote. For a task that changes craft-contrib (e.g. an RFC), find or create the fork as above, then `git -C repos/craft-contrib remote add origin <url>` (URL format in §6).
- A clone the user already has elsewhere is left alone; craft-home always uses its own clone in `repos/`. Branches are made from `upstream/main`, so an outdated fork is fine.

## 2. Start a task worktree

```sh
git -C repos/<repo> fetch upstream
git -C repos/<repo> merge --ff-only upstream/main
git -C repos/<repo> worktree add --no-track ../../work/<task>/<repo> -b <type>/<task> upstream/main
```

- `-C` makes `repos/<repo>` the cwd, so `../../work/...` resolves to `<root>/work/...`. Parent dirs are created.
- The `merge --ff-only` keeps the clone's `main` = `upstream/main`, for tools that branch from `main`. The clone must be on `main` (`git -C repos/<repo> branch --show-current`). If it isn't on `main`, or the merge isn't a fast-forward, stop and tell the user; never reset it on your own.
- Base is `upstream/main`, never the fork's `main`. `--no-track` keeps the branch from tracking storytold; the first push (§3) sets tracking to `origin`.
- Several repos in one task: repeat per repo, same `<task>`.

## Build cache

- Never call `cargo` directly. From inside any worktree of the repo (under `work/` or created by a harness elsewhere), run `<craft-home>/scripts/cargo.sh <args>` (e.g. `test -p <crate>`). It uses `<craft-home>/.cache/target/<repo>` (`<repo>` from the `upstream` remote) as cargo's shared build dir and refuses to run outside a worktree of an app repo or in its main clone.
- From a worktree under `work/<task>/<repo>` the script is `../../../scripts/cargo.sh`.
- Never add `.cargo/config.toml` or other files to the app repo for this.
- All worktrees of one repo share that build dir, so dependencies are built once; the repo's own crates compile once per worktree. The script gives each worktree its own copy of them (a per-worktree `RUSTC_WORKSPACE_WRAPPER` under `.cache/target/<repo>/.craft-home/<id>/`), so a build never reuses another worktree's stale crates.
- Final outputs (the binaries `test` and `run` start) go to the worktree's own `.craft-home/<id>/target`, so a build in another worktree can't swap them mid-test. This needs cargo 1.91 or newer; older cargo puts everything in the worktree's own folder (correct, but dependencies build once per worktree).
- Only `build`, `check`, `test`, `run` and `bench` use the shared build dir. Everything else (`clippy`, `xtask`, `doc`, aliases) gets its own folder per worktree (`.cache/target/<repo>/.craft-home/<id>/isolated`), because clippy replaces the wrapper and rustdoc ignores it; the first such run in a worktree builds the dependencies there once.
- On Windows, cargo can't run that wrapper, so every command uses the worktree's own folder: dependencies build once per worktree.
- Cargo locks the folder: parallel builds of the same repo wait for each other.
- Cleanup of a task does not delete the cache, and the cache grows with each worktree (one copy of the repo's own crates per worktree). To reclaim disk, `rm -rf .cache/target/<repo>` (ask the user first).

## Worktrees made by another tool

Tools (harnesses) create worktrees anywhere, on their own branch names. Detect where you are:

```sh
git rev-parse --show-toplevel
git rev-parse --path-format=absolute --git-dir --git-common-dir   # equal = main clone
git remote get-url upstream
```

| Situation | Do |
| --- | --- |
| Not inside an app repo: not a git repo, or no `upstream` remote, e.g. the craft-home root (there `git remote get-url upstream` failing is expected) | Create our worktree per §2 |
| Inside the main clone `repos/<repo>` (git-dir == common-dir) | Don't edit it; create our worktree per §2 |
| Inside a linked worktree whose `upstream` is `storytold/<repo>`, anywhere on disk | Adopt it |

Adopt:
- `git remote -v`: `origin` = user's fork, `upstream` = storytold (AGENTS.md rule 2). Then `git fetch upstream`.
- No own commits (`git log upstream/main..HEAD` empty): `git merge --ff-only upstream/main`; if it fails, stop and tell the user.
- Own commits, no PR open: `git rebase upstream/main`; if the branch was already pushed, the next push needs `--force-with-lease` (confirm with the user, §4). PR open: `git merge upstream/main`.
- Keep the tool's branch name; renaming can break the tool. Add the absolute worktree path to TASK.md `worktrees:`.

State: TASK.md and notes always live in `<craft-home>/work/<task>/`, wherever the code is. Our worktree is `work/<task>/<repo>`; a tool's worktree is listed by path.

Cleanup: never remove or move a worktree you didn't create (path outside `<craft-home>/work/`); tell the user the tool manages it.

## 3. Work and push

```sh
cd <worktree>                      # path from TASK.md worktrees:
git remote -v                      # origin must be the fork
git status --short                 # review every file first
git add <paths> && git commit -m "<message>"
git push -u origin "$(git branch --show-current)"   # our <type>/<task>, or the tool's branch
```

Add only files that belong to the change, by name. Never add `.env` or other secrets (AGENTS.md rule 6), logs, screenshots or scratch files; if a file looks unrelated, ask the user.

## 4. Update a branch

```sh
git -C work/<task>/<repo> fetch upstream
git -C work/<task>/<repo> rebase upstream/main   # no PR open yet
git -C work/<task>/<repo> merge upstream/main    # PR open: never rebase or force-push
```

Before a rebase of an already pushed branch with no PR, push needs `--force-with-lease`; confirm with the user.

## 5. Cleanup (PR merged or closed; ask the user first)

```sh
id=$(git -C work/<task>/<repo> rev-parse --show-toplevel | cksum | cut -d' ' -f1)   # before removing
git -C repos/<repo> worktree remove ../../work/<task>/<repo>
git -C repos/<repo> branch -D <type>/<task>   # -d fails after squash merges
rm -rf ".cache/target/<repo>/.craft-home/$id" # this worktree's own build folders
rm -r work/<task>                             # includes TASK.md and notes/
```

Only for worktrees under `work/`; see "Worktrees made by another tool". The shared dependency cache in `.cache/target/<repo>` is kept.

Run these in order and stop at the first failure: if `worktree remove` fails (dirty tree), tell the user and do not delete `work/<task>`; never add `--force` without the user's OK. Optionally delete the remote branch: `git -C repos/<repo> push origin --delete <type>/<task>` (confirm first).

## 6. Recovery

| Problem | Fix |
| --- | --- |
| Wrong `origin` | `git -C repos/<repo> remote set-url origin <url>`, with `<url>` = `git@github.com:<user>/<fork>.git` if `gh config get git_protocol` is `ssh`, else `https://github.com/<user>/<fork>.git` |
| Missing `upstream` | `git -C repos/<repo> remote add upstream https://github.com/storytold/<repo>.git` |
| Stale worktree (dir deleted by hand) | `git -C repos/<repo> worktree prune`; list with `git -C repos/<repo> worktree list` |
| Branch already exists | Reuse it: `git -C repos/<repo> worktree add ../../work/<task>/<repo> <type>/<task>`. Check first that it is the same topic (`git log upstream/main..<type>/<task>`); otherwise pick a new task name. |
| Worktree path already registered | `git worktree list`, then `worktree remove` or `prune` |
