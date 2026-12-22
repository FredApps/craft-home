#!/bin/sh
# Run cargo with the shared build cache: <craft-home>/.cache/target/<repo>.
# Works from any linked git worktree of a Craft app clone, wherever a harness
# created it. Refuses the main clone. <repo> comes from the `upstream` remote
# (fallback: the folder name of the main clone).
# `cargo.sh --prune`: lists build folders of worktrees that no longer exist,
# with sizes, and removes them after confirmation.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd -P)
# From a worktree of craft-home itself, use the main checkout's cache.
if c=$(git -C "$root" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) &&
  [ -f "$(dirname "$c")/scripts/cargo.sh" ]; then root=$(dirname "$c"); fi
prune() {
  orphans=
  for own in "$root"/.cache/target/*/.craft-home/*; do
    [ -d "$own" ] || continue
    if [ ! -f "$own/worktree" ]; then
      echo "kept, no worktree record (made before --prune existed; remove by hand if unused): $own"
      continue
    fi
    [ -e "$(cat "$own/worktree")" ] && continue
    orphans="$orphans$own
"
  done
  if [ -z "$orphans" ]; then echo "cargo.sh: no build folders of removed worktrees"; return 0; fi
  total=0
  printf '%s' "$orphans" | while IFS= read -r own; do
    printf '%8s  %s  (worktree %s is gone)\n' "$(du -sh "$own" | cut -f1)" "$own" "$(cat "$own/worktree")"
  done
  total=$(printf '%s' "$orphans" | while IFS= read -r own; do du -sk "$own" | cut -f1; done | awk '{s += $1} END {printf "%.1f", s / 1024}')
  printf 'Remove these folders (%s MB)? [y/N] ' "$total"
  read -r ans || ans=
  case "$ans" in y|Y|yes) ;; *) echo "cargo.sh: nothing removed"; return 0 ;; esac
  printf '%s' "$orphans" | while IFS= read -r own; do rm -rf "$own"; done
  echo "cargo.sh: removed, reclaimed $total MB"
}
if [ "${1:-}" = --prune ]; then prune; exit 0; fi
where="cargo.sh: run inside a worktree of an app repo (not its main clone, not craft-home); now in $(pwd -P)"
git rev-parse --show-toplevel >/dev/null 2>&1 || { echo "$where" >&2; exit 2; }
gitdir=$(git rev-parse --path-format=absolute --git-dir)
common=$(git rev-parse --path-format=absolute --git-common-dir)
[ "$gitdir" != "$common" ] || { echo "$where" >&2; exit 2; }
[ ! -f "$(git rev-parse --show-toplevel)/scripts/sync-skills.sh" ] || { echo "$where" >&2; exit 2; }   # a worktree of craft-home
repo=$(git remote get-url upstream 2>/dev/null | sed 's|/*$||; s|.*[/:]||; s|\.git$||')
[ -n "$repo" ] || repo=$(basename "$(dirname "$common")")
case "$repo" in ""|.|/) echo "cargo.sh: cannot determine <repo>" >&2; exit 2 ;; esac
cache="$root/.cache/target/$repo"
# Cargo names the repo's own crates by workspace-relative path and checks them
# by mtime, so worktrees sharing a build dir would reuse each other's stale
# builds. A rustc wrapper path unique to this worktree goes into the hash of
# workspace members only: they build once per worktree, dependencies stay shared.
id=$(git rev-parse --show-toplevel | cksum | cut -d' ' -f1)
own="$cache/.craft-home/$id"
wrap="$own/rustc"
# Record the worktree path, so --prune can tell when it is gone.
mkdir -p "$own"
[ -f "$own/worktree" ] || git rev-parse --show-toplevel > "$own/worktree"
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    # Windows: cargo can't run a shell-script wrapper, so this worktree gets its
    # own target dir (dependencies build once per worktree there). cygpath gives
    # cargo.exe a C:/... path.
    CARGO_TARGET_DIR=$(cygpath -m "$own/isolated" 2>/dev/null || echo "$own/isolated")
    export CARGO_TARGET_DIR
    exec cargo "$@" ;;
esac
if [ ! -x "$wrap" ]; then
  mkdir -p "${wrap%/*}"
  printf '#!/bin/sh\nexec "$@"\n' > "$wrap.$$"
  chmod +x "$wrap.$$" && mv -f "$wrap.$$" "$wrap"
fi
export RUSTC_WORKSPACE_WRAPPER="$wrap"
# Intermediate artifacts (dependencies, and this worktree's crates) go to the
# shared build dir; final artifacts (binaries that tests and `run` start) go to
# a target dir of this worktree, so a parallel build elsewhere can't swap them.
# Cargo before 1.91 ignores the build dir: everything is then per worktree.
export CARGO_BUILD_BUILD_DIR="$cache"
export CARGO_TARGET_DIR="$own/target"
# Only these subcommands keep the wrapper and so can share the build dir. Any
# other (clippy, xtask, aliases, fix, doc, ...) may run clippy-driver, which
# replaces RUSTC_WORKSPACE_WRAPPER, or rustdoc, which ignores it: they get a
# build and target dir of this worktree. A flag value read as the subcommand lands here
# too, which is slower but never stale.
sub=
for a; do case "$a" in -*|+*) ;; *) sub=$a; break ;; esac; done
case "$sub" in
  ""|build|b|check|c|test|t|run|r|bench) ;;
  *) CARGO_BUILD_BUILD_DIR="$own/isolated"; CARGO_TARGET_DIR="$own/isolated" ;;
esac
exec cargo "$@"
