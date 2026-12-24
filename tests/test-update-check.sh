#!/bin/sh
# Smoke tests for scripts/update-check.sh: throttle, decline and offline states.
# Uses a local bare repo as origin, so no network is needed.
dir=$(cd "$(dirname "$0")" && pwd -P)
# shellcheck source=tests/lib.sh
. "$dir/lib.sh"
REPO=$(cd "$dir/.." && pwd -P)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
HOME=$T/home; export HOME; mkdir -p "$HOME"

remote=$T/remote.git
seed=$T/seed
home=$T/craft-home
state=$home/.cache/update-check

gitc init -q --bare "$remote"
gitc init -q "$seed"
mkdir -p "$seed/scripts"
cp "$REPO/scripts/"*.sh "$seed/scripts/"
cp -R "$REPO/skills" "$seed/skills"
gitc -C "$seed" add -A
gitc -C "$seed" commit -q -m base
gitc -C "$seed" push -q "$remote" HEAD:main
gitc clone -q "$remote" "$home"

upd() { sh "$home/scripts/update-check.sh" "$@"; }
push_commit() {
  printf '%s\n' "$1" >> "$seed/NOTES.txt"
  gitc -C "$seed" add -A
  gitc -C "$seed" commit -q -m "change $1"
  gitc -C "$seed" push -q "$remote" HEAD:main
}
state_value() { sed -n "s/^$1=//p" "$state"; }

# First run fetches (never fetched before) and announces the waiting commit.
push_commit one
out=$(upd)
check "first run announces 1 new commit" contains "$out" "craft-home update available: 1 new commit(s)"
check "fetch time recorded" grep -q '^checked=[1-9]' "$state"

# Within 24 h: no fetch, so a newer remote commit is not seen yet.
push_commit two
out=$(upd)
check "throttle: no fetch within 24 h" contains "$out" "1 new commit(s)"

# --force ignores the throttle.
out=$(upd --force)
check "--force fetches now" contains "$out" "2 new commit(s)"

# --decline: the current origin/main is not announced again.
upd --decline
eq "decline records origin/main" "$(git -C "$home" rev-parse origin/main)" "$(state_value declined)"
out=$(upd --force)
eq "declined update is silent" "" "$out"

# A commit after the decline is announced again.
push_commit three
out=$(upd --force)
check "new commit after decline is announced" contains "$out" "3 new commit(s)"

# Offline: exit 0, and the fetch time is not moved.
before=$(state_value checked)
mv "$remote" "$T/remote.off"
upd --force >/dev/null 2>&1; rc=$?
mv "$T/remote.off" "$remote"
eq "offline exits 0" 0 "$rc"
eq "offline keeps the old fetch time" "$before" "$(state_value checked)"

# A config that names another folder gets a mismatch notice.
mkdir -p "$HOME/.config/craft-home"
printf '%s\n' "$T/elsewhere" > "$HOME/.config/craft-home/root"
out=$(upd)
check "location mismatch reported" contains "$out" "location mismatch"
printf '%s\n' "$(cd "$home" && pwd -P)" > "$HOME/.config/craft-home/root"
out=$(upd)
check "no mismatch when the config names this folder" not_contains "$out" "mismatch"

# Updates apply to main only: on another branch the check stays silent.
gitc -C "$home" checkout -q -b side
out=$(upd --force)
eq "silent off main" "" "$out"

finish
