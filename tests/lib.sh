# shellcheck shell=sh
# Helpers for the smoke tests. Sourced by test-*.sh, not run on its own.
# Tests copy the scripts into a temp folder and run them there, with stubs on
# PATH and a temp HOME. Nothing touches the real HOME or any real repository.
set -u
fails=0
ok() { printf 'ok    %s\n' "$1"; }
bad() { printf 'FAIL  %s\n' "$1" >&2; fails=$((fails + 1)); }
# check <name> <command...>: pass when the command succeeds
check() { name=$1; shift; if "$@"; then ok "$name"; else bad "$name"; fi; }
# eq <name> <expected> <actual>
eq() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1: expected [$2], got [$3]"; fi; }
# contains <text> <part>
contains() { case "$1" in *"$2"*) return 0 ;; esac; return 1; }
not_contains() { ! contains "$@"; }
# same_tree <a> <b>: both folders hold the same files with the same content
same_tree() { diff -r "$1" "$2" >/dev/null 2>&1; }
# gitc: git with a neutral identity for commits made by the tests
gitc() { git -c user.name=test -c user.email=test@example.invalid -c commit.gpgsign=false -c init.defaultBranch=main "$@"; }
# finish: exit 1 when any check failed
finish() {
  if [ "$fails" -eq 0 ]; then echo "passed"; else echo "$fails check(s) failed" >&2; exit 1; fi
}
