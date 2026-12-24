#!/bin/sh
# Smoke tests for scripts/sync-skills.sh.
dir=$(cd "$(dirname "$0")" && pwd -P)
# shellcheck source=tests/lib.sh
. "$dir/lib.sh"
REPO=$(cd "$dir/.." && pwd -P)
T=$(mktemp -d)
bg=
# Stop a sync still running in the background, and make every folder writable
# again (one case makes .cache read-only) so the temp folder can be removed.
trap '[ -n "$bg" ] && kill "$bg" 2>/dev/null; chmod -R u+w "$T" 2>/dev/null; rm -rf "$T"' EXIT
HOME=$T/home; export HOME; mkdir -p "$HOME"

root=$T/craft-home
mkdir -p "$root/scripts"
cp "$REPO/scripts/sync-skills.sh" "$root/scripts/"
cp -R "$REPO/skills" "$root/skills"
run_sync() { sh "$root/scripts/sync-skills.sh" "$@"; }
skill=$root/skills/craft-lookup
copy=$root/.claude/skills/craft-lookup

run_sync >/dev/null 2>&1; rc=$?
eq "first run exits 0" 0 "$rc"
for s in "$root"/skills/*/; do
  n=$(basename "$s")
  check "claude copy of $n" same_tree "$s" "$root/.claude/skills/$n"
  check "agents copy of $n" same_tree "$s" "$root/.agents/skills/$n"
done

# Up-to-date copies are skipped, not rewritten.
touch -t 200001010000 "$copy/SKILL.md"
ref=$T/ref; : > "$ref"
run_sync >/dev/null 2>&1
# shellcheck disable=SC2016  # $1/$2 expand in the inner sh
check "second run leaves up-to-date copies alone" sh -c '[ -f "$1" ] && [ -z "$(find "$1" -newer "$2")" ]' _ "$copy/SKILL.md" "$ref"

# A changed or stale copy is replaced with the skills/ version.
echo stale > "$copy/SKILL.md"
run_sync >/dev/null 2>&1
check "stale copy is replaced" same_tree "$skill" "$copy"

# The names file lists exactly the skills in skills/.
names=$root/.cache/sync-skills.names
# shellcheck disable=SC2016  # $1 expands in the inner sh
eq "names file lists the skills in skills/" \
  "$(sh -c 'cd "$1" && for d in */; do echo "${d%/}"; done' _ "$root/skills" | sort)" \
  "$(sort "$names" 2>/dev/null)"

# Skills the user added are kept, also a craft-* one the script never synced.
# Copies of skills the script synced before (listed in the names file) that
# skills/ no longer ships are removed from both folders.
mkdir -p "$root/.claude/skills/my-skill" "$root/.agents/skills/notes" "$root/.claude/skills/craft-mine" \
  "$root/.claude/skills/craft-removed" "$root/.agents/skills/craft-removed"
echo mine > "$root/.claude/skills/my-skill/SKILL.md"
echo mine > "$root/.agents/skills/notes/NOTES.md"
echo mine > "$root/.claude/skills/craft-mine/SKILL.md"
echo old > "$root/.claude/skills/craft-removed/SKILL.md"
echo old > "$root/.agents/skills/craft-removed/SKILL.md"
echo craft-removed >> "$names"
run_sync >/dev/null 2>&1
eq "user skill kept" mine "$(cat "$root/.claude/skills/my-skill/SKILL.md")"
eq "user note kept" mine "$(cat "$root/.agents/skills/notes/NOTES.md")"
eq "unrecorded craft-mine kept" mine "$(cat "$root/.claude/skills/craft-mine/SKILL.md" 2>/dev/null)"
check "removed craft-* copy deleted" [ ! -e "$root/.claude/skills/craft-removed" ]
check "removed craft-* copy deleted from .agents" [ ! -e "$root/.agents/skills/craft-removed" ]
check "names file no longer lists the removed skill" not_contains "$(cat "$names")" craft-removed

# Without a names file nothing is removed.
rm -f "$names"
mkdir -p "$root/.claude/skills/craft-gone"
echo old > "$root/.claude/skills/craft-gone/SKILL.md"
run_sync >/dev/null 2>&1
eq "no names file: nothing removed" old "$(cat "$root/.claude/skills/craft-gone/SKILL.md" 2>/dev/null)"
check "no names file: names file written" [ -s "$names" ]
rm -rf "$root/.claude/skills/craft-gone"

# An old symlink is replaced by a folder; the link's target is not touched.
rm -rf "$root/.claude/skills"
ln -s "$root/skills" "$root/.claude/skills"
run_sync >/dev/null 2>&1
# shellcheck disable=SC2016  # $1 expands in the inner sh
check "old symlink replaced by a real folder" sh -c '[ -d "$1" ] && [ ! -L "$1" ]' _ "$root/.claude/skills"
check "symlink target untouched" [ -f "$skill/SKILL.md" ]
check "copies rebuilt after symlink" same_tree "$skill" "$copy"

# Lock handling. The lock is a folder; the run holding it writes its PID to
# $lock/pid. Takeover of a stale lock is serialized by the $takeover folder.
lock=$root/.cache/sync-skills.lock
takeover=$root/.cache/sync-skills.lock.takeover
# ago <minutes>: a touch -t time that many minutes in the past (GNU and BSD date)
ago() {
  t=$(($(date +%s) - $1 * 60))
  date -r "$t" +%Y%m%d%H%M.%S 2>/dev/null || date -d "@$t" +%Y%m%d%H%M.%S
}
# A PID that is not alive: a shell that has already exited.
# shellcheck disable=SC2016  # $$ expands in the inner sh
dead=$(sh -c 'echo $$')
# run_bounded <seconds>: run the sync in the background and kill it if it is
# still running after that many seconds. Sets rc and out; timed_out=yes when
# it had to be killed.
run_bounded() {
  rm -f "$T/timed-out"
  sh "$root/scripts/sync-skills.sh" > "$T/out" 2>&1 &
  bg=$!
  (
    n=0
    while [ "$n" -lt "$1" ]; do
      sleep 1
      kill -0 "$bg" 2>/dev/null || exit 0
      n=$((n + 1))
    done
    kill "$bg" 2>/dev/null && : > "$T/timed-out"
  ) &
  dog=$!
  wait "$bg"; rc=$?
  wait "$dog"
  bg=
  out=$(cat "$T/out")
  if [ -e "$T/timed-out" ]; then timed_out=yes; else timed_out=no; fi
}
# no_leftovers: no lock, takeover or other sync-skills.* entries but the names
no_leftovers() {
  [ -z "$(find "$root/.cache" -name 'sync-skills.*' ! -name sync-skills.names)" ] &&
    [ -z "$(find "$root/.cache" -name 'skill.*')" ]
}

# A normal run leaves no lock and no takeover folder behind.
run_sync >/dev/null 2>&1
check "normal run: no lock or takeover folder left" no_leftovers

# A lock without a pid file older than a minute is left by a killed run: taken over.
mkdir -p "$lock"; touch -t "$(ago 5)" "$lock"
echo stale > "$copy/SKILL.md"
run_bounded 15
eq "stale lock (no pid, 5 min): exit 0" 0 "$rc"
check "stale lock (no pid, 5 min): copies synced" same_tree "$skill" "$copy"
check "stale lock (no pid, 5 min): lock released" [ ! -e "$lock" ]

# A lock whose PID is not alive is stale, however young.
mkdir -p "$lock"; echo "$dead" > "$lock/pid"
echo stale > "$copy/SKILL.md"
run_bounded 15
eq "dead pid lock: exit 0" 0 "$rc"
check "dead pid lock: copies synced" same_tree "$skill" "$copy"
check "dead pid lock: lock released" [ ! -e "$lock" ]

# A lock older than 10 minutes is stale even when its PID is alive (PID reuse).
mkdir -p "$lock"; echo "$$" > "$lock/pid"; touch -t "$(ago 20)" "$lock"
echo stale > "$copy/SKILL.md"
run_bounded 15
eq "old lock with live pid: exit 0" 0 "$rc"
check "old lock with live pid: copies synced" same_tree "$skill" "$copy"
check "old lock with live pid: lock released" [ ! -e "$lock" ]

# A fresh lock without a pid file (its run has not written it yet) is live:
# the run gives up after about 10 s, with exit 3.
mkdir "$lock"
run_bounded 15
eq "live lock: exit 3" 3 "$rc"
eq "live lock: finished within the bound" no "$timed_out"
check "live lock: message" contains "$out" "another sync is still running"
rm -rf "$lock"

# A lock with a live PID younger than 10 minutes is never removed, even when
# it is older than a minute.
mkdir "$lock"; echo "$$" > "$lock/pid"; touch -t "$(ago 5)" "$lock"
run_bounded 15
eq "live pid lock (5 min): exit 3" 3 "$rc"
eq "live pid lock (5 min): finished within the bound" no "$timed_out"
check "live pid lock (5 min): message" contains "$out" "another sync is still running"
check "live pid lock (5 min): lock kept" [ -d "$lock" ]
eq "live pid lock (5 min): pid file untouched" "$$" "$(cat "$lock/pid" 2>/dev/null)"
rm -rf "$lock"

# A takeover folder older than a minute is left by a killed run: removed, and
# it does not block taking over a stale lock.
mkdir -p "$lock" "$takeover"; touch -t "$(ago 20)" "$lock"; touch -t "$(ago 5)" "$takeover"
run_bounded 15
eq "old takeover folder: exit 0" 0 "$rc"
check "old takeover folder: removed" [ ! -e "$takeover" ]
check "old takeover folder: lock released" [ ! -e "$lock" ]
rm -rf "$lock" "$takeover"

# A fresh takeover folder means another run is taking the lock over: the stale
# lock is not removed without it, and the run gives up within the same bound.
mkdir -p "$lock" "$takeover"; echo "$dead" > "$lock/pid"; touch -t "$(ago 20)" "$lock"
run_bounded 15
eq "takeover held: exit 3" 3 "$rc"
eq "takeover held: finished within the bound" no "$timed_out"
check "takeover held: stale lock not removed" [ -d "$lock" ]
eq "takeover held: pid file untouched" "$dead" "$(cat "$lock/pid" 2>/dev/null)"
rm -rf "$lock" "$takeover"

# A stale lock that cannot be removed (read-only .cache) does not make the run
# spin forever: it gives up with exit 3. Root ignores the permissions: skipped.
if [ "$(id -u)" -eq 0 ]; then
  echo "skip  stale lock that cannot be removed (running as root)"
else
  mkdir -p "$lock"; echo "$dead" > "$lock/pid"; touch -t "$(ago 20)" "$lock"
  chmod a-w "$root/.cache"
  run_bounded 15
  chmod u+w "$root/.cache"
  eq "unremovable stale lock: finished within the bound" no "$timed_out"
  eq "unremovable stale lock: exit 3" 3 "$rc"
  rm -rf "$lock" "$takeover"
fi

# The run writes its own PID to the lock, and on exit removes the lock only if
# it still holds that PID. A diff stub (the run compares each skill with diff)
# records the pid file, then puts another live PID in it.
real_diff=$(command -v diff)
mkdir -p "$T/bin"
cat > "$T/bin/diff" <<STUB
#!/bin/sh
if [ ! -e "$T/seen-pid" ]; then
  cat "$lock/pid" > "$T/seen-pid" 2>/dev/null
  echo "$$" > "$lock/pid"
fi
exec "$real_diff" "\$@"
STUB
chmod +x "$T/bin/diff"
PATH=$T/bin:$PATH sh "$root/scripts/sync-skills.sh" >/dev/null 2>&1 &
bg=$!
run_pid=$bg
wait "$bg"; rc=$?
bg=
eq "foreign pid: run exits 0" 0 "$rc"
eq "the run writes its own PID to the lock" "$run_pid" "$(cat "$T/seen-pid" 2>/dev/null)"
check "foreign pid lock not removed on exit" [ -d "$lock" ]
eq "foreign pid lock: pid file untouched" "$$" "$(cat "$lock/pid" 2>/dev/null)"
rm -rf "$lock" "${T:?}/bin" "$T/seen-pid"

# --record-root writes the checkout path for agents.
run_sync --record-root >/dev/null 2>&1
eq "--record-root writes the checkout path" "$(cd "$root" && pwd -P)" "$(cat "$HOME/.config/craft-home/root")"

finish
