-- Defines :Lazydiff at startup without loading the plugin's Lua modules.
-- Everything heavy is required inside the callbacks, so a lazy.nvim
-- `cmd = { "Lazydiff" }` stub and this file agree on the same entry point.
if vim.g.loaded_lazydiff then
  return
end
vim.g.loaded_lazydiff = true

vim.api.nvim_create_user_command("Lazydiff", function(args)
  require("lazydiff.commands").dispatch(args.fargs, args.bang)
end, {
  nargs = "*",
  bang = true,
  desc = "lazydiff.vim",
  complete = function(arglead, cmdline, pos)
    return require("lazydiff.commands").complete(arglead, cmdline, pos)
  end,
})
