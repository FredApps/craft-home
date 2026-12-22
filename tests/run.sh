#!/bin/sh
# Run every smoke test. Exit 1 if any test fails.
dir=$(cd "$(dirname "$0")" && pwd -P)
status=0
for t in "$dir"/test-*.sh; do
  sh "$t" || status=1
done
exit "$status"
