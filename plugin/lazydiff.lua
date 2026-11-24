-- Defines the :Lazydiff commands at startup without loading the plugin's Lua
-- modules. Everything heavy is required inside the callbacks, so a lazy.nvim
-- `cmd = { "Lazydiff", ... }` stub and this file agree on the entry points.
if vim.g.loaded_lazydiff then
  return
end
vim.g.loaded_lazydiff = true

local function complete(arglead, cmdline)
  return require("lazydiff.commands").complete(arglead, cmdline)
end

vim.api.nvim_create_user_command("Lazydiff", function(a)
  require("lazydiff.commands").diff(a.fargs)
end, { nargs = "*", complete = complete, desc = "lazydiff: review a diff, branch or range" })

vim.api.nvim_create_user_command("LazydiffShow", function(a)
  require("lazydiff.commands").show(a.fargs)
end, { nargs = "?", complete = complete, desc = "lazydiff: review a commit (default HEAD)" })

vim.api.nvim_create_user_command("LazydiffStaged", function()
  require("lazydiff").staged()
end, { nargs = 0, desc = "lazydiff: review staged changes" })

vim.api.nvim_create_user_command("LazydiffBranch", function()
  require("lazydiff").branch()
end, { nargs = 0, desc = "lazydiff: review the current branch against upstream/base" })

vim.api.nvim_create_user_command("LazydiffWorktree", function()
  require("lazydiff").worktree()
end, { nargs = 0, desc = "lazydiff: review the work tree against HEAD" })

vim.api.nvim_create_user_command("LazydiffClose", function()
  require("lazydiff").close()
end, { nargs = 0, desc = "lazydiff: close the modal" })
