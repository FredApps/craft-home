#!/bin/sh
# Copy skills/ into the folders agents load skills from: .claude/skills (Claude
# Code) and .agents/skills (Codex). Real copies, not symlinks, so it also works
# on Windows. Edit skills/ only: the copies are gitignored and replaced here.
# Runs at onboarding, after craft-update, and at every session start
# (update-check.sh). Skips folders that are already up to date.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd -P)
tmp="$root/.cache/skills.$$"
trap 'rm -rf "$tmp"' EXIT
# ponytail: no lock; two sessions starting at once may both copy, the last one
# wins and the next run repairs any mix-up (checked by the diff below).
for d in "$root/.claude" "$root/.agents"; do
  diff -r "$root/skills" "$d/skills" >/dev/null 2>&1 && continue
  mkdir -p "$d" "$root/.cache"
  rm -rf "$tmp"
  cp -R "$root/skills" "$tmp"
  rm -rf "$d/skills"
  mv "$tmp" "$d/skills"
done
