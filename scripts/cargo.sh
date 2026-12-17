#!/bin/sh
# Run cargo with the shared build cache: <craft-home>/.cache/target/<repo>.
# Works from any linked git worktree of a Craft app clone, wherever a harness
# created it. Refuses the main clone. <repo> comes from the `upstream` remote
# (fallback: the folder name of the main clone).
set -eu
root=$(cd "$(dirname "$0")/.." && pwd -P)
git rev-parse --show-toplevel >/dev/null 2>&1 ||
  { echo "cargo.sh: not inside a git worktree (now in $(pwd -P))" >&2; exit 2; }
gitdir=$(git rev-parse --path-format=absolute --git-dir)
common=$(git rev-parse --path-format=absolute --git-common-dir)
[ "$gitdir" != "$common" ] ||
  { echo "cargo.sh: run inside a worktree, never in the main clone ($(pwd -P))" >&2; exit 2; }
repo=$(git remote get-url upstream 2>/dev/null | sed 's|/*$||; s|.*[/:]||; s|\.git$||') || repo=
[ -n "$repo" ] || repo=$(basename "$(dirname "$common")")
case "$repo" in ""|.|/) echo "cargo.sh: cannot determine <repo>" >&2; exit 2 ;; esac
export CARGO_TARGET_DIR="$root/.cache/target/$repo"
exec cargo "$@"
