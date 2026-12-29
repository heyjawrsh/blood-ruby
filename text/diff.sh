#!/bin/sh
# Runs both sides on generated input and reports agreement per operation.
#   text/diff.sh [--extra] [SEED] [GENERATOR...]     (from the worktree root, after build-probe.sh)
# Input, expected and actual output stay in dist/text-diff/.
set -eu
unset CDPATH
root=$(cd "$(dirname "$0")/.." && pwd)
ruby="$(mise where ruby@4.1.0)/bin/ruby"
extra=
if [ "${1:-}" = --extra ]; then extra=--extra; shift; fi
seed=${1:-1}
[ $# -gt 0 ] && shift
work="$root/dist/text-diff"
mkdir -p "$work"
"$ruby" "$root/text/tools/generate.rb" $extra "$seed" "$@" > "$work/input"
"$ruby" "$root/text/reference.rb" $extra < "$work/input" > "$work/expected"
status=0
"$root/dist/text-probe" $extra < "$work/input" > "$work/actual" || status=$?
[ $status -eq 0 ] || echo "text-probe exited $status"
"$ruby" "$root/text/tools/compare.rb" "$work"
