#!/usr/bin/env bash
# Live check of the terminal modal against the REAL lazydiff binary, in tmux,
# with a throwaway XDG tree and tests/live/init.lua (not the user's config).
# Env: LIVE_GITSIGNS=1 also loads gitsigns when it is installed.
set -uo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
command -v lazydiff >/dev/null || { echo "  skip  lazydiff not installed"; exit 0; }
S=${NVIM_PLUGIN_SCRIPTS:-$HOME/.config/nvim/.claude/skills/nvim-create-and-integrate-plugin/scripts}
# shellcheck source=/dev/null
source "$S/tmux_smoke.sh"
tmp=$(mktemp -d)
mkdir -p "$tmp/data" "$tmp/state" "$tmp/cache" "$tmp/config" "$tmp/plain"
bash "$root/tests/fixtures/mkrepo.sh" "$tmp/repo"
fail=0
chk() { "$@" || fail=1; }
start() { # width height [extra env]
  smoke_start "$1" "$2" env XDG_DATA_HOME="$tmp/data" XDG_STATE_HOME="$tmp/state" \
    XDG_CACHE_HOME="$tmp/cache" XDG_CONFIG_HOME="$tmp/config" HOME="$HOME" ${3:-X=1} \
    nvim --clean -u "$root/tests/live/init.lua"
  smoke_keys ":cd $tmp/repo" Enter
}
# C-\ C-n leaves terminal mode first: the modal keeps focus after it opens.
cmd() { smoke_keys 'C-\' C-n; smoke_keys ":$1" Enter; sleep "${2:-1.5}"; }
n() { smoke_screen | sed 's/^/        |/'; }

echo "== open variants"
start 140 45
cmd 'Lazydiff'; chk smoke_expect 'lazydiff: '; chk smoke_reject 'E[0-9]+:'; [ -n "${SHOW:-}" ] && n
smoke_keys C-c; sleep 0.8; chk smoke_reject 'lazydiff: '
cmd 'Lazydiff main..feature'; chk smoke_expect 'main\.\.feature'; chk smoke_expect 'new\.txt|app\.txt'
smoke_keys Escape; sleep 1
cmd 'LazydiffClose' 1; chk smoke_reject 'main\.\.feature'
cmd 'Lazydiff main...feature -- src'; chk smoke_expect 'app\.txt'; cmd LazydiffClose
cmd 'LazydiffShow'; chk smoke_expect 'lazydiff: show'; cmd LazydiffClose
cmd 'LazydiffStaged'; chk smoke_expect 'lazydiff: staged'; chk smoke_expect 'README'; cmd LazydiffClose
cmd 'LazydiffBranch'; chk smoke_expect 'lazydiff: branch'; cmd LazydiffClose
cmd 'LazydiffWorktree'; chk smoke_expect 'lazydiff: worktree'; chk smoke_expect 'app\.txt'

echo "== open-while-open"
cmd 'LazydiffWorktree'; chk smoke_expect 'worktree'
cmd 'Lazydiff main..feature'; chk smoke_expect 'main\.\.feature'; chk smoke_reject 'lazydiff: worktree'
cmd 'lua require("lazydiff").toggle()' 1; chk smoke_reject 'main\.\.feature'

echo "== toggle + resize"
cmd 'lua require("lazydiff").toggle({mode="worktree"})'; chk smoke_expect 'worktree'
smoke_resize 90 28; sleep 1; chk smoke_expect 'worktree'; chk smoke_reject 'E[0-9]+:'
smoke_resize 160 50; sleep 1; chk smoke_expect 'worktree'
cmd 'lua require("lazydiff").toggle()' 1; chk smoke_reject 'lazydiff: worktree'

echo "== LazydiffClosed"
cmd 'lua vim.g.closed_count=0'; cmd 'LazydiffWorktree'; cmd LazydiffClose 1
cmd 'echo "closed=" . g:closed_count' 0.5; chk smoke_expect 'closed=1'

echo "== bad targets"
cmd 'Lazydiff -x' 1; chk smoke_reject 'lazydiff: diff'; chk smoke_reject 'E[0-9]+:'; chk smoke_expect 'lazydiff: '
smoke_keys Enter 2>/dev/null
cmd 'Lazydiff nosuchref' 2.5; chk smoke_reject 'E[0-9]+:'; n | tail -14; smoke_keys Enter 2>/dev/null
cmd 'Lazydiff HEAD -- ../outside' 2; n | tail -8; smoke_keys Enter 2>/dev/null
smoke_stop

echo "== non-git dir"
start 140 45
smoke_keys ":cd $tmp/plain" Enter
cmd 'LazydiffWorktree' 1; chk smoke_expect 'not inside a git repository'
smoke_keys Enter 2>/dev/null; smoke_stop

echo "== lazydiff missing from PATH"
mkdir -p "$tmp/bin"
for b in nvim git sh env; do ln -s "$(command -v "$b")" "$tmp/bin/$b"; done
smoke_start 140 45 env PATH="$tmp/bin" XDG_DATA_HOME="$tmp/data" XDG_STATE_HOME="$tmp/state" \
  XDG_CACHE_HOME="$tmp/cache" XDG_CONFIG_HOME="$tmp/config" \
  nvim --clean -u "$root/tests/live/init.lua"
sleep 1
cmd 'checkhealth lazydiff' 2; chk smoke_expect 'not executable'; chk smoke_expect 'plenary.nvim found'; chk smoke_expect 'git found'
cmd 'LazydiffWorktree' 1; chk smoke_expect 'is not executable'
smoke_stop

if [ "${LIVE_GITSIGNS_RUN:-1}" = 1 ] && [ -d "$HOME/.local/share/nvim/lazy/gitsigns.nvim" ]; then
  echo "== gitsigns refresh"
  start 140 45 LIVE_GITSIGNS=1
  cmd 'edit src/app.txt' 1
  cmd 'lua vim.g.gs=0; require("gitsigns").refresh = (function(o) return function(...) vim.g.gs=vim.g.gs+1 return o(...) end end)(require("gitsigns").refresh)' 0.5
  cmd 'LazydiffWorktree'; cmd LazydiffClose 1
  cmd 'echo "gs=" . g:gs' 0.5; chk smoke_expect 'gs=[1-9]'
  smoke_stop
fi
rm -rf "$tmp"
exit $fail
