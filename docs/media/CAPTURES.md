# Captures

All recorded hermetically (`nvim --clean`, fixture repo in /tmp, no user config). Fixture: branch `main` with `src/app.txt` and `README.txt`, branch `feature` that changes `src/app.txt` and adds `src/new.txt`.

- `docs/media/modal-open.png`: the modal after `:Lazydiff main..feature`. A rounded float about 90% of the editor, titled `lazydiff: diff main..feature`, showing lazydiff's file tree (`src/app.txt` M, `src/new.txt` A) on the left and a side-by-side diff on the right, with its key legend along the bottom; nvim shows `-- TERMINAL --`. Keys: `:Lazydiff main..feature`. Belongs in README "Usage" / the feature overview.
- `docs/media/modal-open.gif`: the same flow as a clip: open the modal, press Esc to close it (the editor is back), then `:Lazydiff nosuchref`. Keys: `:Lazydiff main..feature`, `Esc`, `:Lazydiff nosuchref`. Belongs in the README header or "Usage".
- `docs/media/error-popup.png`: what a failed lazydiff run looks like. The modal is gone and an error message in red reads `lazydiff exited with code 1:` followed by the last lines lazydiff printed (git: ambiguous argument 'nosuchref'). Keys: `:Lazydiff nosuchref`. Belongs in README "Troubleshooting" or "Errors".
- `docs/media/checkhealth.png`: `:checkhealth lazydiff` with everything OK: Neovim version, where the plugin was loaded from, plenary.nvim, popup.nvim, git, the lazydiff path and its version. Keys: `:checkhealth lazydiff`. Belongs in README "Requirements" / "Troubleshooting".
- Not captured as images (text only): the non-git-directory error (`<dir> is not inside a git repository`), a bad target such as `-x` (`lazydiff: bad diff target "-x": it must not start with '-'`), and the missing-binary health line (`lazydiff is not executable`); see `tests/live/terminal-modal.sh`.
