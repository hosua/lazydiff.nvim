--- lazydiff.nvim: public API.
---
--- Runs the lazydiff terminal UI in a centred floating terminal. One modal at
--- a time: open() while a modal is up focuses it when the request is the same
--- and replaces it when it differs.
---
--- setup() is optional and safe to call twice: every entry point resolves the
--- config on first use.
local config = require "lazydiff.config"
local args = require "lazydiff.args"

local M = {}

--- @param opts table|nil user overrides, merged over config.defaults
function M.setup(opts)
  config.resolve(opts)
end

local function err(msg)
  vim.notify("lazydiff: " .. msg, vim.log.levels.ERROR)
end

--- Root of the work tree around `dir`, or nil and git's complaint.
--- @param dir string
--- @return string|nil root, string|nil why
local function git_root(dir)
  local Job = require "plenary.job"
  local job = Job:new { command = "git", args = { "rev-parse", "--show-toplevel" }, cwd = dir }
  local ok, out = pcall(job.sync, job, 5000)
  if not ok then
    return nil, tostring(out)
  end
  if job.code ~= 0 then
    return nil, table.concat(job:stderr_result(), " ")
  end
  return out[1]
end

--- Writes patch text to a temporary file lazydiff can read.
--- @param text string
--- @return string|nil path
local function write_patch(text)
  local path = vim.fn.tempname() .. ".patch"
  local Path = require "plenary.path"
  local ok = pcall(function()
    Path:new(path):write(text, "w")
  end)
  return ok and path or nil
end

--- @param spec LazydiffSpec|nil
--- @return boolean opened
function M.open(spec)
  spec = vim.deepcopy(spec or {})
  local cfg = config.get()
  local has_ui, ui = pcall(require, "lazydiff.ui")
  if not has_ui then
    err("popup.nvim is required but could not be loaded: " .. tostring(ui))
    return false
  end

  if vim.fn.executable(cfg.cmd) ~= 1 then
    err(("%q is not executable. Install lazydiff or set `cmd` in setup(). See :checkhealth lazydiff."):format(cfg.cmd))
    return false
  end
  local cwd = spec.cwd or vim.fn.getcwd()
  if vim.fn.isdirectory(cwd) ~= 1 then
    err(("cwd %q is not a directory"):format(cwd))
    return false
  end
  if args.needs_repo(spec) then
    local root, why = git_root(cwd)
    if not root then
      err(("%s is not inside a git repository%s"):format(cwd, why and why ~= "" and (" (" .. why .. ")") or ""))
      return false
    end
  end

  -- Same request: just come back to it. Different request: replace it.
  local key = args.key(spec)
  if ui.is_open() then
    if ui.current_key() == key then
      ui.focus()
      return true
    end
    ui.close()
  end

  local tmpfile
  if spec.mode == "patch" and spec.stdin and spec.stdin ~= "" then
    tmpfile = write_patch(spec.stdin)
    if not tmpfile then
      err "could not write the patch text to a temporary file"
      return false
    end
  elseif spec.mode == "patch" and spec.target and vim.fn.filereadable(spec.target) ~= 1 then
    err(("patch file %q is not readable"):format(spec.target))
    return false
  end

  local argv, why = args.build(cfg.cmd, spec, tmpfile)
  if not argv then
    if tmpfile then
      vim.fn.delete(tmpfile)
    end
    err(why or "bad request")
    return false
  end
  return ui.open {
    argv = argv,
    cwd = cwd,
    title = ("%s: %s"):format(cfg.title, args.describe(spec)),
    key = key,
    cfg = cfg,
    tmpfile = tmpfile,
  }
end

--- @param target string|nil range, branch or ref, passed to `lazydiff diff`
--- @param paths string[]|nil
--- @param cwd string|nil
function M.diff(target, paths, cwd)
  return M.open { mode = "diff", target = target, paths = paths, cwd = cwd }
end

--- @param ref string|nil default HEAD
--- @param cwd string|nil
function M.show(ref, cwd)
  return M.open { mode = "show", target = ref, cwd = cwd }
end

--- @param cwd string|nil
function M.staged(cwd)
  return M.open { mode = "staged", cwd = cwd }
end

--- @param cwd string|nil
function M.branch(cwd)
  return M.open { mode = "branch", cwd = cwd }
end

--- @param cwd string|nil
function M.worktree(cwd)
  return M.open { mode = "worktree", cwd = cwd }
end

--- @param file_or_text string path of a patch file, or the patch text itself
--- @param cwd string|nil
function M.patch(file_or_text, cwd)
  if vim.fn.filereadable(file_or_text) == 1 then
    return M.open { mode = "patch", target = file_or_text, cwd = cwd }
  end
  return M.open { mode = "patch", stdin = file_or_text, cwd = cwd }
end

function M.close()
  require("lazydiff.ui").close()
end

--- @return boolean
function M.is_open()
  return require("lazydiff.ui").is_open()
end

--- Closes the modal when one is open, otherwise opens it with `opts`.
--- @param opts LazydiffSpec|nil
function M.toggle(opts)
  if M.is_open() then
    M.close()
    return false
  end
  return M.open(opts)
end

return M
