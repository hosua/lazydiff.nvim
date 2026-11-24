-- Init for the tmux smoke tests: this checkout and its two dependencies.
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:gsub("^@", ""), ":p:h:h:h")
vim.opt.runtimepath:prepend(root)
for _, dep in ipairs { "popup.nvim", "plenary.nvim" } do
  for _, p in ipairs { root .. "/../" .. dep, root .. "/.tests/" .. dep, vim.fn.stdpath "data" .. "/lazy/" .. dep } do
    if vim.uv.fs_stat(p) then
      vim.opt.runtimepath:append(p)
      break
    end
  end
end
vim.cmd "runtime plugin/popup.lua"
vim.cmd "runtime plugin/lazydiff.lua"
require("lazydiff").setup {}
