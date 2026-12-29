#!/bin/sh
# Builds the release program at dist/blood-ruby.
set -eu
cd "$(dirname "$0")/.." >/dev/null
blood="${BLOOD:-$HOME/.blood/bin/blood}"
mkdir -p dist
"$blood" build ruby.cli.main -o dist/blood-ruby
