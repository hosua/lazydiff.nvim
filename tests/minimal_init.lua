-- Init for `make test` and `make integration`: this checkout, plenary.nvim and
-- popup.nvim on the runtimepath, nothing else. `-u NONE` still leaves
-- ~/.config/nvim on the runtimepath and the rtp loader beats package.path, so
-- prove which copy got loaded.
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:gsub("^@", ""), ":p:h:h")
vim.opt.runtimepath:prepend(root)

--- First existing directory among the candidates, else clone `url` into the
--- git-ignored .tests dir (a fresh machine or CI).
local function find(name, env, url)
  local candidates = {
    vim.env[env] or "",
    root .. "/../" .. name, -- sibling checkout, as in the nvim config's submodules/
    vim.fn.stdpath "data" .. "/lazy/" .. name,
    root .. "/.tests/" .. name,
  }
  for _, p in ipairs(candidates) do
    if p ~= "" and vim.uv.fs_stat(p) then
      return vim.fn.fnamemodify(p, ":p")
    end
  end
  local dest = root .. "/.tests/" .. name
  local out = vim.fn.system { "git", "clone", "--depth=1", url, dest }
  if vim.v.shell_error ~= 0 then
    io.stderr:write(("FATAL: no %s found and cloning %s failed:\n%s\n"):format(name, url, out))
    os.exit(2)
  end
  return dest
end

vim.opt.runtimepath:append(find("plenary.nvim", "PLENARY_DIR", "https://github.com/nvim-lua/plenary.nvim"))
vim.opt.runtimepath:append(find("popup.nvim", "POPUP_DIR", "https://github.com/hosua/popup.nvim"))
vim.cmd "runtime plugin/plenary.vim"
vim.cmd "runtime plugin/popup.lua"
vim.cmd "runtime plugin/lazydiff.lua"

local src = debug.getinfo(require("lazydiff").setup, "S").source:gsub("^@", "")
if vim.fn.fnamemodify(src, ":p"):sub(1, #root) ~= root then
  io.stderr:write(("FATAL: testing %s, not this checkout (%s)\n"):format(src, root))
  os.exit(2)
end
