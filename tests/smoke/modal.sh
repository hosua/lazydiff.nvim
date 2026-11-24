#!/usr/bin/env bash
# The modal in a real TUI with the fake lazydiff: border, title, the process's
# output, resize, and closing when the process exits.
set -euo pipefail
cd "$(dirname "$0")/../.."
source tests/smoke/lib.sh
data=$(mktemp -d)
repo=$(mktemp -d)
git -C "${repo}" init -q -b main
git -C "${repo}" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
smoke_start 120 40 env XDG_DATA_HOME="${data}" XDG_STATE_HOME="${data}" XDG_CACHE_HOME="${data}" \
    PATH="${PWD}/tests/bin:${PATH}" nvim --clean -u tests/smoke/init.lua
smoke_keys ":cd ${repo}" Enter
smoke_keys ':Lazydiff main..dev -- a.lua' Enter
smoke_expect 'lazydiff: diff main\.\.dev'
smoke_expect 'FAKE LAZYDIFF diff main\.\.dev -- a\.lua'
smoke_expect '╭'
smoke_expect '╰'
smoke_reject 'E[0-9]+:'
smoke_resize 80 24
smoke_expect 'lazydiff: diff main\.\.dev'
smoke_expect 'FAKE LAZYDIFF diff'
smoke_keys q
smoke_reject 'FAKE LAZYDIFF'
smoke_reject '╭'
smoke_keys ':LazydiffShow' Enter
smoke_expect 'lazydiff: show'
smoke_expect 'FAKE LAZYDIFF show'
smoke_keys C-\\ C-n
smoke_keys ':LazydiffClose' Enter
smoke_reject 'FAKE LAZYDIFF'
smoke_reject 'E[0-9]+:'
smoke_stop
rm -rf "${data}" "${repo}"
