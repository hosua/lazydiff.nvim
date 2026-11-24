# lazydiff.vim

Run the lazydiff Git diff reviewer in a floating terminal modal

## Install

Private repo: lazy.nvim loads the local checkout, and only clones from
GitHub (which needs `gh auth setup-git`) when the checkout is missing.

```lua
-- lua/configs/lazy.lua
dev = { path = "~/dev", fallback = true },

-- lua/plugins/lazydiff.lua
return { { "hosua/lazydiff.vim", dev = true, cmd = { "Lazydiff" }, opts = {} } }
```

## Commands

| Command | What it does |
|---|---|

## Default keymaps

None are installed unless `keymaps = true`. Suggested:

| Key | Command |
|---|---|

## Configuration

Every option, with its default:

```lua
require("lazydiff").setup {
  notify = true,
}
```

## Health

`:checkhealth lazydiff`

## Development

```bash
make test         # headless unit tests, no dependencies
make integration  # against a throwaway XDG tree
make check        # stylua --check
```
