#!/usr/bin/env bash
# The real lazydiff in the modal, when it is installed.
set -euo pipefail
cd "$(dirname "$0")/../.."
if ! command -v lazydiff >/dev/null; then
    echo "  skip  lazydiff is not installed"
    exit 0
fi
source tests/smoke/lib.sh
data=$(mktemp -d)
repo=$(mktemp -d)
git -C "${repo}" init -q -b main
echo one >"${repo}/f.txt"
git -C "${repo}" add f.txt
git -C "${repo}" -c user.email=t@t -c user.name=t commit -q -m one
echo two >>"${repo}/f.txt"
smoke_start 140 45 env XDG_DATA_HOME="${data}" XDG_STATE_HOME="${data}" XDG_CACHE_HOME="${data}" \
    nvim --clean -u tests/smoke/init.lua
smoke_keys ":cd ${repo}" Enter
smoke_keys ':LazydiffWorktree' Enter
sleep 1.5
smoke_expect 'lazydiff: worktree'
smoke_expect 'f\.txt'
smoke_reject 'E[0-9]+:'
smoke_keys C-c
sleep 0.5
smoke_reject 'lazydiff: worktree'
smoke_stop
rm -rf "${data}" "${repo}"
