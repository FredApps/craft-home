#!/bin/sh
# Smoke tests for scripts/cargo.sh: the mbx environment and refusal cases.
# mbx is stubbed: it prints its arguments and the environment cargo.sh sets.
dir=$(cd "$(dirname "$0")" && pwd -P)
# shellcheck source=tests/lib.sh
. "$dir/lib.sh"
REPO=$(cd "$dir/.." && pwd -P)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
HOME=$T/home; export HOME; mkdir -p "$HOME"

# PATH without any real mbx, for the "mbx missing" case
nombx=
old_ifs=$IFS; IFS=:
for p in $PATH; do [ -x "$p/mbx" ] || nombx=${nombx:+$nombx:}$p; done
IFS=$old_ifs

mkdir -p "$T/bin"
cat > "$T/bin/mbx" <<'STUB'
#!/bin/sh
printf 'cache=%s\ngc=%s\n' "${MBX_CACHE_DIR-unset}" "${MBX_GC_MAX_TOTAL_SIZE-unset}"
printf 'args=%s\n' "$*"
printf 'argc=%s\n' "$#"
STUB
chmod +x "$T/bin/mbx"
PATH=$T/bin:$PATH; export PATH

# craft-home: a git repo holding cargo.sh and sync-skills.sh
hub=$T/craft-home
mkdir -p "$hub/scripts"
cp "$REPO/scripts/cargo.sh" "$REPO/scripts/sync-skills.sh" "$hub/scripts/"
gitc init -q "$hub"
gitc -C "$hub" add -A
gitc -C "$hub" commit -q -m base
real=$(cd "$hub" && pwd -P)

# An app main clone and a worktree of it
app=$T/app
mkdir -p "$app" "$T/work"
gitc -C "$app" init -q
gitc -C "$app" commit -q --allow-empty -m base
wt=$T/work/app-feat
gitc -C "$app" worktree add -q -b feat/x "$wt"

run_cargo() { ( cd "$1" && shift && sh "$hub/scripts/cargo.sh" "$@" ); }
field() { printf '%s\n' "$1" | sed -n "s/^$2=//p"; }

# From an app worktree: mbx runs with the shared cache and the arguments as given
out=$(run_cargo "$wt" build -p demo "two words"); rc=$?
eq "worktree: exits 0" 0 "$rc"
eq "worktree: MBX_CACHE_DIR is the shared cache" "$real/.cache/mbx" "$(field "$out" cache)"
eq "worktree: MBX_GC_MAX_TOTAL_SIZE is set" 30GiB "$(field "$out" gc)"
eq "worktree: arguments pass through" "build -p demo two words" "$(field "$out" args)"
eq "worktree: argument count kept" 4 "$(field "$out" argc)"

# From a worktree of craft-home the cache still is the main checkout's
hubwt=$T/work/craft-home-wt
gitc -C "$hub" worktree add -q -b wt-hub "$hubwt"
out=$(cd "$wt" && sh "$hubwt/scripts/cargo.sh" check)
eq "script in a craft-home worktree: main checkout's cache" "$real/.cache/mbx" "$(field "$out" cache)"

# Refusals: exit 2, mbx not run
out=$(run_cargo "$app" build 2>&1); rc=$?
eq "refuses the main clone: exit 2" 2 "$rc"
check "refuses the main clone: message" contains "$out" "not its main clone"
check "refuses the main clone: mbx not run" not_contains "$out" "args="

out=$(run_cargo "$hubwt" build 2>&1); rc=$?
eq "refuses a craft-home worktree: exit 2" 2 "$rc"
check "refuses a craft-home worktree: mbx not run" not_contains "$out" "args="

mkdir -p "$T/nogit"
out=$(run_cargo "$T/nogit" build 2>&1); rc=$?
eq "refuses outside git: exit 2" 2 "$rc"
check "refuses outside git: message" contains "$out" "run inside a worktree"

out=$(cd "$wt" && PATH=$nombx sh "$hub/scripts/cargo.sh" build 2>&1); rc=$?
eq "no mbx on PATH: exit 2" 2 "$rc"
check "no mbx on PATH: message" contains "$out" "mbx not found"

finish
