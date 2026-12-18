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
repo=$(git remote get-url upstream 2>/dev/null | sed 's|/*$||; s|.*[/:]||; s|\.git$||')
[ -n "$repo" ] || repo=$(basename "$(dirname "$common")")
case "$repo" in ""|.|/) echo "cargo.sh: cannot determine <repo>" >&2; exit 2 ;; esac
export CARGO_TARGET_DIR="$root/.cache/target/$repo"
# Cargo names the repo's own crates by workspace-relative path and checks them
# by mtime, so worktrees sharing CARGO_TARGET_DIR would reuse each other's
# stale builds. A rustc wrapper path unique to this worktree goes into the hash
# of workspace members only: they build once per worktree, dependencies stay shared.
id=$(git rev-parse --show-toplevel | cksum | cut -d' ' -f1)
wrap="$CARGO_TARGET_DIR/.craft-home/$id/rustc"
if [ ! -x "$wrap" ]; then
  mkdir -p "${wrap%/*}"
  printf '#!/bin/sh\nexec "$@"\n' > "$wrap.$$"
  chmod +x "$wrap.$$" && mv -f "$wrap.$$" "$wrap"
fi
export RUSTC_WORKSPACE_WRAPPER="$wrap"
# `cargo clippy` replaces RUSTC_WORKSPACE_WRAPPER with clippy-driver, so clippy
# gets its own target dir per worktree (dependencies are re-checked there once).
for a; do
  case "$a" in
    -*|+*) ;;
    clippy) CARGO_TARGET_DIR="${wrap%/*}/clippy"; break ;;
    *) break ;;
  esac
done
exec cargo "$@"
