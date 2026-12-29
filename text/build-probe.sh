#!/bin/sh
# Builds dist/text-probe. Run from the worktree root.
set -eu
unset CDPATH
export PATH="$HOME/.blood/bin:$PATH"
root=$(cd "$(dirname "$0")/.." && pwd)
"$root/text/stage.sh"
cd "$root/dist/text-workspace"
blood build ruby.text_probe.main -o "$root/dist/text-probe"
