#!/bin/sh
# Everything that has to pass before a commit is done. Needs CRuby 4.1.0 and its source tree for the
# generated files: see text/tools/gen_encodings.rb.
set -eu
cd "$(dirname "$0")/.." >/dev/null
blood="${BLOOD:-$HOME/.blood/bin/blood}"
ruby="${RUBY:-$(mise where ruby@4.1.0)/bin/ruby}"
"$ruby" tools/gen_nodes.rb --check
"$ruby" text/tools/gen_encodings.rb --check
"$ruby" text/tools/gen_transcoders.rb --check
"$blood" check
"$blood" lint
# The tests of a class run many programs, each twice, and a busy machine takes its time.
BLOOD_TEST_TIMEOUT_MS="${BLOOD_TEST_TIMEOUT_MS:-300000}" "$blood" test
scripts/build.sh
