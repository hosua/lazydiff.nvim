--- Ex command callbacks and ref completion.
local args = require "lazydiff.args"

local M = {}

--- Branches, remotes and tags of the repo around the cwd, for completion.
--- @return string[]
function M.refs()
  local ok, Job = pcall(require, "plenary.job")
  if not ok then
    return {}
  end
  local job = Job:new {
    command = "git",
    args = { "for-each-ref", "--format=%(refname:short)", "refs/heads", "refs/remotes", "refs/tags" },
  }
  local res_ok, out = pcall(job.sync, job, 2000)
  if not res_ok or job.code ~= 0 then
    return {}
  end
  return out
end

--- Completes the first word with refs. After `--` it completes paths.
--- @param arglead string
--- @param cmdline string
--- @return string[]
function M.complete(arglead, cmdline)
  local words = vim.split(cmdline, "%s+", { trimempty = true })
  local after_dashes = vim.tbl_contains(words, "--")
  if after_dashes then
    return vim.fn.getcompletion(arglead, "file")
  end
  local done = #words - ((cmdline:match "%s$") and 0 or 1)
  if done >= 2 then
    return { "--" }
  end
  return vim.tbl_filter(function(r)
    return vim.startswith(r, arglead)
  end, M.refs())
end

--- :Lazydiff [target] [-- paths...]
--- @param fargs string[]
function M.diff(fargs)
  local target, paths, why = args.parse_cmd_args(fargs)
  if why then
    vim.notify("lazydiff: " .. why, vim.log.levels.ERROR)
    return
  end
  require("lazydiff").diff(target, paths)
end

--- :LazydiffShow [ref]
--- @param fargs string[]
function M.show(fargs)
  require("lazydiff").show(fargs[1])
end

return M
