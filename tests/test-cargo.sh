#!/bin/sh
# Smoke tests for scripts/cargo.sh: subcommand routing and refusal cases.
# cargo is stubbed: it prints the environment that cargo.sh sets.
dir=$(cd "$(dirname "$0")" && pwd -P)
# shellcheck source=lib.sh
. "$dir/lib.sh"
REPO=$(cd "$dir/.." && pwd -P)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
HOME=$T/home; export HOME; mkdir -p "$HOME"

mkdir -p "$T/bin"
cat > "$T/bin/cargo" <<'EOF'
#!/bin/sh
printf 'target=%s\nbuild=%s\nwrapper=%s\n' "$CARGO_TARGET_DIR" "$CARGO_BUILD_BUILD_DIR" "$RUSTC_WORKSPACE_WRAPPER"
printf 'args=%s\n' "$*"
EOF
chmod +x "$T/bin/cargo"
PATH=$T/bin:$PATH; export PATH

# craft-home: a git repo holding cargo.sh and sync-skills.sh
hub=$T/craft-home
mkdir -p "$hub/scripts"
cp "$REPO/scripts/cargo.sh" "$REPO/scripts/sync-skills.sh" "$hub/scripts/"
gitc init -q "$hub"
gitc -C "$hub" add -A
gitc -C "$hub" commit -q -m base
real=$(cd "$hub" && pwd -P)

# An app main clone with an upstream remote, and a worktree of it
app=$T/app
mkdir -p "$app" "$T/work"
gitc -C "$app" init -q
gitc -C "$app" commit -q --allow-empty -m base
gitc -C "$app" remote add upstream https://github.com/storytold/artcraft.git
wt=$T/work/artcraft-feat
gitc -C "$app" worktree add -q -b feat/x "$wt"
id=$(cd "$wt" && git rev-parse --show-toplevel | cksum | cut -d' ' -f1)
own=$real/.cache/target/artcraft/.craft-home/$id

run_cargo() { ( cd "$1" && shift && sh "$hub/scripts/cargo.sh" "$@" ); }
field() { printf '%s\n' "$1" | sed -n "s/^$2=//p"; }

# build from a worktree: shared build dir, per-worktree target and wrapper
out=$(run_cargo "$wt" build -p demo); rc=$?
eq "build exits 0" 0 "$rc"
eq "build uses the shared build dir" "$real/.cache/target/artcraft" "$(field "$out" build)"
eq "build target is per worktree" "$own/target" "$(field "$out" target)"
eq "build wrapper is per worktree" "$own/rustc" "$(field "$out" wrapper)"
check "wrapper is created and executable" [ -x "$own/rustc" ]
eq "arguments pass through" "build -p demo" "$(field "$out" args)"

# shared subcommands and a global flag before the subcommand
for sub in test check; do
  out=$(run_cargo "$wt" "$sub")
  eq "$sub shares the build dir" "$real/.cache/target/artcraft" "$(field "$out" build)"
done
out=$(run_cargo "$wt" --locked test)
eq "--locked test shares the build dir" "$real/.cache/target/artcraft" "$(field "$out" build)"

# other subcommands get their own build and target dir
out=$(run_cargo "$wt" clippy -p demo)
eq "clippy build dir is isolated" "$own/isolated" "$(field "$out" build)"
eq "clippy target dir is isolated" "$own/isolated" "$(field "$out" target)"

# refusals: exit 2, nothing run
out=$(run_cargo "$app" build 2>&1); rc=$?
eq "refuses the main clone: exit 2" 2 "$rc"
check "refuses the main clone: message" contains "$out" "not its main clone"

hubwt=$T/work/craft-home-wt
gitc -C "$hub" worktree add -q -b wt-hub "$hubwt"
out=$(run_cargo "$hubwt" build 2>&1); rc=$?
eq "refuses a craft-home worktree: exit 2" 2 "$rc"
check "refuses a craft-home worktree: message" contains "$out" "not craft-home"

mkdir -p "$T/nogit"
out=$(run_cargo "$T/nogit" build 2>&1); rc=$?
eq "refuses outside git: exit 2" 2 "$rc"
check "refuses outside git: message" contains "$out" "run inside a worktree"

# repo name without an upstream remote: the main clone's folder name
mkdir -p "$T/myapp"
gitc -C "$T/myapp" init -q
gitc -C "$T/myapp" commit -q --allow-empty -m base
gitc -C "$T/myapp" worktree add -q -b feat/y "$T/work/myapp-y"
out=$(run_cargo "$T/work/myapp-y" build)
eq "repo falls back to the folder name" "$real/.cache/target/myapp" "$(field "$out" build)"

finish
