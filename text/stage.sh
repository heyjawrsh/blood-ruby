#!/bin/sh
# Stages num/, text/ and text/probe/ as a workspace in dist/text-workspace, because Blood 0.0.26
# only resolves path dependencies inside one. With arguments, runs `blood` with them there:
#   text/stage.sh test    text/stage.sh check    text/stage.sh lint
set -eu
unset CDPATH
export PATH="$HOME/.blood/bin:$PATH"
root=$(cd "$(dirname "$0")/.." && pwd)
stage="$root/dist/text-workspace"
mkdir -p "$stage"
rsync -a --delete --include='*/' --include='*.blood' --exclude='*' --prune-empty-dirs "$root/num" "$stage/"
rsync -a --delete --include='*/' --exclude='/text/probe/***' --include='*.blood' --exclude='*' --prune-empty-dirs "$root/text" "$stage/"
rsync -a --delete --include='*/' --include='*.blood' --exclude='*' --prune-empty-dirs "$root/text/probe" "$stage/"
printf 'Workspace { members: ["num", "text", "probe"] }\n' > "$stage/workspace.blood"
if [ $# -gt 0 ]; then
    cd "$stage"
    exec blood "$@"
fi
