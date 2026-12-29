#!/bin/sh
# Builds dist/regex-probe. Run from the worktree root.
set -eu
blood=${BLOOD:-$HOME/.blood/bin/blood}
root=$(pwd)
mkdir -p "$root/dist"
if [ -f "$root/workspace.blood" ]; then
  "$blood" build ruby.regex.probe.main -o "$root/dist/regex-probe"
  exit
fi
# A path dependency only resolves inside a workspace, so stage one under dist/.
stage=$root/dist/probe-ws
mkdir -p "$stage"
rsync -a --delete --exclude tools --exclude corpus "$root/regex/" "$stage/regex/"
printf 'Workspace { members: ["regex", "regex/probe"] }\n' > "$stage/workspace.blood"
cd "$stage"
"$blood" build ruby.regex.probe.main -o "$root/dist/regex-probe"
