#!/bin/sh
# Copy each skill in skills/ into the folders agents load skills from:
# .claude/skills (Claude Code) and .agents/skills (Codex). Real copies, not
# symlinks, so it also works on Windows. Edit skills/ only: the copies are
# replaced here. Other skills in those folders are left alone, except copies
# named craft-* that no longer exist in skills/ (removed upstream).
# Runs at onboarding, after craft-update, and at every session start
# (update-check.sh). Skips skills that are already up to date.
# --record-root (onboarding) also writes the main craft-home checkout to
# ~/.config/craft-home/root, where agents look it up (AGENTS.md).
set -eu
root=$(cd "$(dirname "$0")/.." && pwd -P)
if [ "${1:-}" = --record-root ]; then
  main=$root
  # From a worktree of craft-home, record its main checkout.
  if c=$(git -C "$root" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) &&
    [ -f "$(dirname "$c")/scripts/sync-skills.sh" ]; then main=$(dirname "$c"); fi
  # Windows: a C:/... path that PowerShell agents can use too.
  if command -v cygpath >/dev/null 2>&1; then main=$(cygpath -m "$main"); fi
  mkdir -p "$HOME/.config/craft-home"
  printf '%s\n' "$main" > "$HOME/.config/craft-home/root"
fi
mkdir -p "$root/.cache"
lock="$root/.cache/sync-skills.lock"
i=0
until mkdir "$lock" 2>/dev/null; do
  # A lock older than a minute is left over from a killed run: take it over.
  if [ -n "$(find "$lock" -maxdepth 0 -mmin +1 2>/dev/null)" ]; then rm -rf "$lock"; continue; fi
  # Another sync is running (maybe started before a pull): wait for it, then
  # sync again, so the copies match skills/ as it is now. Give up after 10 s.
  i=$((i + 1))
  [ "$i" -le 10 ] || { echo "sync-skills: another sync is still running; skill copies not refreshed, run this again" >&2; exit 3; }
  sleep 1
done
tmp="$root/.cache/skill.$$"
trap 'rm -rf "$tmp" "$lock"' EXIT
for d in "$root/.claude/skills" "$root/.agents/skills"; do
  # Older checkouts had these as symlinks to skills/ (or, on Windows, as small
  # text files): remove the link itself, never what it points to.
  if [ -L "$d" ] || [ -f "$d" ]; then rm -f "$d"; fi
  mkdir -p "$d"
  for c in "$d"/craft-*; do
    if [ -d "$c" ] && [ ! -d "$root/skills/${c##*/}" ]; then rm -rf "$c"; fi
  done
  for s in "$root"/skills/*/; do
    s=${s%/}
    n=${s##*/}
    diff -r "$s" "$d/$n" >/dev/null 2>&1 && continue
    rm -rf "$tmp"
    cp -R "$s" "$tmp"
    rm -rf "${d:?}/${n:?}"
    mv "$tmp" "$d/$n"
  done
done
