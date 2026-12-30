#!/bin/sh
# Builds dist/text-probe from the workspace.
set -eu
unset CDPATH
cd "$(dirname "$0")/.."
"${BLOOD:-$HOME/.blood/bin/blood}" build ruby.text_probe.main -o dist/text-probe
