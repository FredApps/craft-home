#!/bin/sh
# Run cargo with the shared build cache: <craft-home>/.cache/target/<repo>.
# Use from inside work/<task>/<repo>, e.g. `../../../scripts/cargo.sh test -p <crate>`.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd -P)
here=$(pwd -P)
case "$here/" in
  "$root"/work/*/*/*) ;;
  *) echo "cargo.sh: run it from inside work/<task>/<repo> (now in $here)" >&2; exit 2 ;;
esac
repo=$(printf '%s\n' "${here#"$root"/work/}" | cut -d/ -f2)
export CARGO_TARGET_DIR="$root/.cache/target/$repo"
exec cargo "$@"
