# lazydiff.nvim

Opens the `lazydiff` Git diff reviewer in a floating terminal that covers about 90% of the editor. You press a key, review a diff, quit lazydiff, and land back in the buffer you left. It is the glue for the `lazydiff` binary and for other plugins that want a diff reviewer, such as git-gud.nvim.

<div align="center" markdown="1">

![The lazydiff modal after :Lazydiff main..feature, with the file tree on the left, a side-by-side diff on the right and the key legend along the bottom](docs/media/modal-open.png)

*`:Lazydiff main..feature` opens lazydiff in a floating terminal*

</div>

<div align="center" markdown="1">

![Opening the modal, pressing Esc to close it, then running :Lazydiff nosuchref, which prints an error](docs/media/modal-open.gif)

*Open the modal, close it with Esc, then try a ref that does not exist*

</div>

## Requirements

- Neovim 0.11 or newer.
- `lazydiff` on `PATH` (tested with 0.1.0-alpha.16), or `cmd` pointing at it.
- `git`.
- [plenary.nvim](https://github.com/nvim-lua/plenary.nvim) and `hosua/popup.nvim`, which opens the float.

## Install

Private repo: lazy.nvim loads the local checkout, and only clones from GitHub (which needs `gh auth setup-git`) when the checkout is missing.

```lua
-- lua/configs/lazy.lua
dev = { path = "~/dev", fallback = true },

-- lua/plugins/lazydiff.lua
return {
  {
    "hosua/lazydiff.nvim",
    dev = true,
    cmd = { "Lazydiff", "LazydiffShow", "LazydiffStaged", "LazydiffBranch", "LazydiffWorktree", "LazydiffClose" },
    dependencies = { "nvim-lua/plenary.nvim", "hosua/popup.nvim" },
    opts = {},
  },
}
```

## Commands

| Command | What it does |
|---|---|
| `:Lazydiff [target] [-- paths]` | Reviews the work tree, or `target` (a branch, `a..b`, `a...b`). Paths after `--` limit the diff. |
| `:LazydiffShow [ref]` | Reviews one commit, `HEAD` when you give no ref. |
| `:LazydiffStaged` | Reviews staged changes. |
| `:LazydiffBranch` | Reviews the current branch against its upstream or base. |
| `:LazydiffWorktree` | Reviews the work tree against `HEAD`. |
| `:LazydiffClose` | Stops lazydiff and closes the modal. |

Targets and refs complete from the branches, remotes and tags of the repo around the current directory.

## Keymaps

The plugin installs none. Suggested:

```lua
map("n", "<leader>gd", "<cmd>Lazydiff<cr>", { desc = "lazydiff worktree diff" })
map("n", "<leader>gS", "<cmd>LazydiffStaged<cr>", { desc = "lazydiff staged" })
map("n", "<leader>gB", "<cmd>LazydiffBranch<cr>", { desc = "lazydiff branch" })
```

Inside the modal you are in terminal mode and lazydiff gets every key. It closes when lazydiff exits (lazydiff's own quit keys, Ctrl-C and Esc worked when this was written). To leave the modal without quitting, press `<C-\><C-n>`, then run `:LazydiffClose` or move to another window. Coming back to the window puts you in terminal mode again.

## Lua API

```lua
local lazydiff = require "lazydiff"
lazydiff.open { mode = "diff", target = "main..dev", paths = { "lua/" }, cwd = "/path/to/repo" }
lazydiff.diff("main", { "lua/" }, cwd)
lazydiff.show("HEAD~1", cwd)
lazydiff.staged(cwd)
lazydiff.branch(cwd)
lazydiff.worktree(cwd)
lazydiff.patch("/tmp/change.patch", cwd) -- a file, or the patch text itself
lazydiff.toggle { mode = "branch" }      -- closes when open, else opens
lazydiff.is_open()
lazydiff.close()
```

`open` takes `mode` (`diff`, `show`, `staged`, `branch`, `worktree`, `patch`), `target`, `paths`, `cwd` (default: the current directory) and `stdin` (patch text). It returns `true` when the modal opened or was already showing the same request.

Only one modal exists. Opening the same request again focuses it. Opening a different one closes the old modal (it fires `LazydiffClosed`) and opens the new one.

Patch text is written to a temporary file that lazydiff reads, and the file is deleted when the modal closes. lazydiff needs the terminal for its own keys, so the text is not piped through stdin.

## Configuration

Every option, with its default:

```lua
require("lazydiff").setup {
  -- The lazydiff executable: a name on PATH or a full path.
  cmd = "lazydiff",
  -- Size of the modal: a fraction of the editor (1 or less) or a number of cells.
  width = 0.9,
  height = 0.9,
  -- Any nvim_open_win border.
  border = "rounded",
  -- Start of the float title. The mode and target follow it: "lazydiff: diff main..dev".
  title = "lazydiff",
  -- Not set by default. fun(code: integer), runs after the modal closed.
  -- on_close = function(code) end,
}
```

Calling `setup` again replaces the earlier options.

Sample configuration that opens a slightly smaller modal and reloads a status line after review:

```lua
{
  "hosua/lazydiff.nvim",
  cmd = { "Lazydiff", "LazydiffStaged" },
  opts = {
    width = 0.8,
    height = 0.8,
    on_close = function() vim.cmd "redrawstatus" end,
  },
}
```

## After the modal closes

You may have staged or edited files inside lazydiff, so on every close the plugin runs `:checktime` and calls `require("gitsigns").refresh()` when gitsigns is loaded.

It also fires `User LazydiffClosed` with `data = { code = <exit code> }`:

```lua
vim.api.nvim_create_autocmd("User", {
  pattern = "LazydiffClosed",
  callback = function(a) print("lazydiff exited with " .. a.data.code) end,
})
```

The code is `-1` when something closed the window from outside. When lazydiff exits with a non-zero code (a bad target, for example), you get an error message with the last lines it printed.

## Highlight groups

The modal uses popup.nvim's groups, which are links to your theme. This plugin defines none.

| Group | Links to |
|---|---|
| `PopupNormal` | `NormalFloat` |
| `PopupBorder` | `FloatBorder` |
| `PopupTitle` | `Title` |

Override them with `:hi PopupBorder ...` in your colorscheme.

## Data on disk

None, apart from the temporary patch file described above.

## Troubleshooting

Run `:checkhealth lazydiff`. It checks Neovim, plenary, popup.nvim, git, whether `cmd` is executable, and prints the lazydiff version.

<div align="center" markdown="1">

![The :checkhealth lazydiff report with every check passing, listing the Neovim version, plenary.nvim, popup.nvim, git and the lazydiff path and version](docs/media/checkhealth.png)

*`:checkhealth lazydiff` with everything in order*

</div>

When lazydiff exits with a non-zero code, the modal closes and you get an error message with the last lines it printed:

<div align="center" markdown="1">

![A red error message reading lazydiff exited with code 1, followed by git's ambiguous argument message for nosuchref](docs/media/error-popup.png)

*`:Lazydiff nosuchref` fails and shows what lazydiff printed*

</div>

- "not executable": lazydiff is not on the `PATH` Neovim started with. Set `cmd` to the full path.
- "not inside a git repository": the modal runs in the current directory unless you pass `cwd`. Pass the repo root from the caller.

## Development

```bash
make test         # plenary busted specs, headless
make integration  # fake lazydiff in the real modal, plus one run of the real binary if installed
make smoke        # tmux screen capture
make check        # stylua --check
```

The tests look for plenary.nvim and popup.nvim next to this checkout, then in lazy's data dir, and clone them into `.tests/` otherwise. Set `PLENARY_DIR` or `POPUP_DIR` to use another copy.
