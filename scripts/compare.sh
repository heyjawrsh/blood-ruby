#!/bin/sh
# Runs a Ruby program with CRuby 4.1.0 and with dist/blood-ruby, plain and with GC stress, and shows
# where they differ. Nothing shown means the same. Build first with scripts/build.sh.
#   scripts/compare.sh FILE
set -eu
ruby="${RUBY:-$(mise where ruby@4.1.0)/bin/ruby}"
ours="$(cd "$(dirname "$0")/.." >/dev/null && pwd)/dist/blood-ruby"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
# Addresses are never the same.
run() {
    "$@" 2>&1 </dev/null | LC_ALL=C sed -E 's/0x[0-9a-f]{8,}/0x0/g'
}
run "$ruby" -W0 "$1" >"$tmp/cruby"
run "$ours" -W0 "$1" >"$tmp/ours"
BLOOD_RUBY_GC_STRESS=1 run "$ours" -W0 "$1" >"$tmp/stress"
status=0
diff "$tmp/cruby" "$tmp/ours" || status=1
diff "$tmp/ours" "$tmp/stress" >/dev/null || { echo "different with GC stress:"; diff "$tmp/ours" "$tmp/stress"; status=1; } || status=1
exit $status
