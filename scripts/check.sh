#!/bin/sh
# Everything that has to pass before a commit is done. Needs CRuby 4.1.0 for the generated files.
set -eu
cd "$(dirname "$0")/.." >/dev/null
blood="${BLOOD:-$HOME/.blood/bin/blood}"
ruby="${RUBY:-$(mise where ruby@4.1.0)/bin/ruby}"
"$ruby" tools/gen_nodes.rb --check
"$blood" check
"$blood" lint
"$blood" test
scripts/build.sh
