--- :checkhealth lazydiff
local M = {}

function M.check()
  local h = vim.health
  h.start "lazydiff.nvim"
  if vim.fn.has "nvim-0.11" == 1 then
    h.ok("Neovim " .. tostring(vim.version()))
  else
    h.error "Neovim >= 0.11 is required (jobstart term, native float borders)"
  end
  -- Which copy is loaded matters when a dev checkout and a lazy clone coexist.
  local src = debug.getinfo(require("lazydiff").setup, "S").source:gsub("^@", "")
  h.info("loaded from " .. vim.fn.fnamemodify(src, ":~"))

  if pcall(require, "plenary") then
    h.ok "plenary.nvim found"
  else
    h.error "plenary.nvim not found: add it to the plugin's dependencies"
  end
  if pcall(require, "popup.float") then
    h.ok "popup.nvim found"
  else
    h.error "popup.nvim not found: add `hosua/popup.nvim` to the plugin's dependencies"
  end

  if vim.fn.executable "git" == 1 then
    h.ok "git found"
  else
    h.error "git is not on PATH"
  end

  local cmd = require("lazydiff.config").get().cmd
  if vim.fn.executable(cmd) ~= 1 then
    h.error(("`%s` is not executable"):format(cmd), {
      "Install lazydiff and put it on PATH, or point `cmd` at it: require('lazydiff').setup { cmd = '/path/to/lazydiff' }",
    })
    return
  end
  local path = vim.fn.exepath(cmd)
  h.ok(("`%s` found at %s"):format(cmd, path ~= "" and path or cmd))
  local res = vim.system({ cmd, "--version" }, { text = true }):wait(3000)
  local version = vim.trim((res.stdout or "") .. (res.stderr or ""))
  if res.code == 0 and version ~= "" then
    h.ok("lazydiff version " .. version:match "[^\n]+")
  else
    h.warn(("`%s --version` did not answer (exit %s)"):format(cmd, tostring(res.code)))
  end
end

return M
