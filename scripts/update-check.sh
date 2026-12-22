#!/bin/sh
# Tell the agent at session start whether craft-home has new commits on origin/main.
# Usage: scripts/update-check.sh [--force | --decline]
#   (none)     fetch at most once per 24h, print one line if an update is waiting
#   --force    ignore the 24h throttle and fetch now
#   --decline  remember the current origin/main so it is not announced again
# <craft-home> is the MAIN checkout: found from this script's location, and if
# that is a linked worktree, the main worktree. State: <craft-home>/.cache/update-check
# (lines checked=<unix time>, declined=<sha>). Silent when there is nothing to say;
# never fails or blocks (always exit 0, offline is fine). Also refreshes this
# checkout's skill copies (scripts/sync-skills.sh).
sh "$(dirname "$0")/sync-skills.sh" >/dev/null 2>&1 ||
  echo "craft-home skill copies were not refreshed. Run sh \"$(cd "$(dirname "$0")" && pwd -P)/sync-skills.sh\"; if skills changed, ask the user to reopen the session."
root=$(cd "$(dirname "$0")/.." 2>/dev/null && pwd -P) || exit 0
gitdir=$(git -C "$root" rev-parse --path-format=absolute --git-dir 2>/dev/null) || exit 0
common=$(git -C "$root" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || exit 0
[ "$gitdir" = "$common" ] || root=$(dirname "$common")
# Agents find craft-home through ~/.config/craft-home/root (AGENTS.md). If it
# names another folder (moved, re-cloned, or a second copy), say so.
rec=$(cat "$HOME/.config/craft-home/root" 2>/dev/null) || rec=
if [ -n "$rec" ] && [ "$( (cd "$rec" 2>/dev/null && pwd -P) )" != "$root" ]; then
  echo "craft-home location mismatch: ~/.config/craft-home/root names $rec, but this session runs in $root. Before other work, ask the user which craft-home folder to use; to use this one, run sh \"$root/scripts/sync-skills.sh\" --record-root."
fi
state="$root/.cache/update-check"
mkdir -p "$root/.cache" 2>/dev/null || exit 0
checked=0 declined=
if [ -f "$state" ]; then
  checked=$(sed -n 's/^checked=//p' "$state")
  declined=$(sed -n 's/^declined=//p' "$state")
fi
case "$checked" in ""|*[!0-9]*) checked=0 ;; esac
save() { printf 'checked=%s\ndeclined=%s\n' "$checked" "$declined" > "$state" 2>/dev/null; }
head=$(git -C "$root" rev-parse -q --verify origin/main 2>/dev/null)

if [ "${1:-}" = "--decline" ]; then
  declined=$head
  save
  exit 0
fi

now=$(date +%s)
if [ "${1:-}" = "--force" ] || [ $((now - checked)) -ge 86400 ]; then
  t=
  command -v timeout >/dev/null 2>&1 && t="timeout 10"
  # Only a successful fetch starts the next 24h wait; offline, retry next session.
  # lowSpeed* stops a stalled HTTPS fetch where `timeout` is missing (macOS).
  # Keep the user's own SSH command (key, agent), just make it non-interactive.
  ssh=${GIT_SSH_COMMAND:-$(git -C "$root" config core.sshCommand 2>/dev/null || echo ssh)}
  # $t is a word list (empty or "timeout 10"): it must split.
  # shellcheck disable=SC2086
  if GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND="$ssh -o BatchMode=yes -o ConnectTimeout=8" \
    $t git -C "$root" -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=10 \
    fetch -q origin main </dev/null >/dev/null 2>&1; then
    checked=$now
    save
  fi
  head=$(git -C "$root" rev-parse -q --verify origin/main 2>/dev/null)
fi

[ -n "$head" ] && [ "$head" != "$declined" ] || exit 0
# Updates apply to main only; another branch checked out means someone is
# working on craft-home itself.
[ "$(git -C "$root" branch --show-current 2>/dev/null)" = main ] || exit 0
n=$(git -C "$root" rev-list --count HEAD..origin/main 2>/dev/null)
case "$n" in ""|0|*[!0-9]*) exit 0 ;; esac
echo "craft-home update available: $n new commit(s). Ask the user once: \"craft-home has updates ($n new commit(s)). Update now?\" Yes -> run craft-update. No -> run sh \"$root/scripts/update-check.sh\" --decline."
exit 0
