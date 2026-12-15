# Hermetic: --clean nvim with tests/smoke/init.lua, fixture repo under /tmp.
Output docs/media/modal-open.gif
Set Shell bash
Set FontSize 14
Set Width 1400
Set Height 800
Set Padding 8
Set TypingSpeed 40ms
Hide
Type "export PS1='$ ' XDG_DATA_HOME=/tmp/lazydiff-demo/x XDG_STATE_HOME=/tmp/lazydiff-demo/x XDG_CACHE_HOME=/tmp/lazydiff-demo/x XDG_CONFIG_HOME=/tmp/lazydiff-demo/x" Enter
Type "P=$PWD; rm -rf /tmp/lazydiff-demo; mkdir -p /tmp/lazydiff-demo/bin; bash docs/tapes/fixture.sh /tmp/lazydiff-demo/repo; mkdir -p /tmp/lazydiff-demo/lazydiff.nvim/tests; cp -r $P/lua $P/plugin /tmp/lazydiff-demo/lazydiff.nvim/; cp -r $P/tests/smoke /tmp/lazydiff-demo/lazydiff.nvim/tests/; cp -r $P/../popup.nvim $P/../../submodules/popup.nvim /tmp/lazydiff-demo/ 2>/dev/null; cp -rL $HOME/.local/share/nvim/lazy/plenary.nvim /tmp/lazydiff-demo/; for b in lazydiff nvim git sh env; do ln -s $(command -v $b) /tmp/lazydiff-demo/bin/$b; done" Enter
Type "export PATH=/tmp/lazydiff-demo/bin; cd /tmp/lazydiff-demo/repo; clear" Enter
Type "nvim --clean -u /tmp/lazydiff-demo/lazydiff.nvim/tests/smoke/init.lua" Enter
Sleep 1.5s
Show
Type ":Lazydiff main..feature" Enter
Sleep 2.5s
Screenshot docs/media/modal-open.png
Sleep 500ms
Escape
Sleep 1s
Type ":Lazydiff nosuchref" Enter
Sleep 2.5s
Screenshot docs/media/error-popup.png
Sleep 500ms
