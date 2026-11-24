-- Throwaway init for the live script: this checkout, popup.nvim, plenary and
-- (when present) gitsigns on the rtp. Never the user's config.
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:gsub("^@", ""), ":p:h:h:h")
vim.opt.runtimepath:prepend(root)
local lazy = vim.env.LIVE_LAZY or (vim.env.HOME .. "/.local/share/nvim/lazy")
for _, p in ipairs { root .. "/../popup.nvim", lazy .. "/plenary.nvim" } do
  if vim.uv.fs_stat(p) then
    vim.opt.runtimepath:append(p)
  end
end
vim.opt.shortmess:append "I"
vim.opt.swapfile = false
if vim.env.LIVE_GITSIGNS == "1" and vim.uv.fs_stat(lazy .. "/gitsigns.nvim") then
  vim.opt.runtimepath:append(lazy .. "/gitsigns.nvim")
  require("gitsigns").setup {}
end
vim.cmd "runtime plugin/plenary.vim"
vim.cmd "runtime plugin/popup.lua"
vim.cmd "runtime plugin/lazydiff.lua"
require("lazydiff").setup {}
vim.api.nvim_create_autocmd("User", {
  pattern = "LazydiffClosed",
  callback = function(a)
    vim.g.closed_count = (vim.g.closed_count or 0) + 1
    vim.g.closed_code = a.data and a.data.code
  end,
})
