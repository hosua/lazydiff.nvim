--- Pure: turns an open() request into the argv lazydiff is started with,
--- the title text, and a key that says whether two requests are the same.
--- Nothing here touches windows, jobs or the disk.
local M = {}

M.modes = { "diff", "show", "staged", "branch", "worktree", "patch" }

--- @class LazydiffSpec
--- @field mode "diff"|"show"|"staged"|"branch"|"worktree"|"patch"|nil default "diff"
--- @field target string|nil range, branch or ref for diff and show, the patch file for patch
--- @field paths string[]|nil limit a diff to these paths
--- @field cwd string|nil directory to run in, default the current one
--- @field stdin string|nil patch text, handed to lazydiff as a temporary file

--- A ref or range never starts with "-", so a target that does would be read
--- by lazydiff as a flag.
--- @param s any
--- @return boolean
local function plain(s)
  return type(s) == "string" and s ~= "" and s:sub(1, 1) ~= "-"
end

--- @param cmd string
--- @param spec LazydiffSpec
--- @param patch_file string|nil path to use for a patch given as text
--- @return string[]|nil argv, string|nil err
function M.build(cmd, spec, patch_file)
  local mode = spec.mode or "diff"
  local argv = { cmd }
  if mode == "diff" or mode == "staged" then
    argv[#argv + 1] = "diff"
    if mode == "staged" then
      argv[#argv + 1] = "--staged"
    elseif spec.target ~= nil and spec.target ~= "" then
      if not plain(spec.target) then
        return nil, ("bad diff target %q: it must not start with '-'"):format(tostring(spec.target))
      end
      argv[#argv + 1] = spec.target
    end
    if spec.paths and #spec.paths > 0 then
      argv[#argv + 1] = "--"
      vim.list_extend(argv, spec.paths)
    end
  elseif mode == "show" then
    argv[#argv + 1] = "show"
    if spec.target ~= nil and spec.target ~= "" then
      if not plain(spec.target) then
        return nil, ("bad ref %q: it must not start with '-'"):format(tostring(spec.target))
      end
      argv[#argv + 1] = spec.target
    end
  elseif mode == "branch" then
    argv[#argv + 1] = "--branch"
  elseif mode == "worktree" then
    argv[#argv + 1] = "--worktree"
  elseif mode == "patch" then
    local file = patch_file or spec.target
    if file == nil or file == "" then
      return nil, "patch needs a file or the patch text"
    end
    vim.list_extend(argv, { "patch", file })
  else
    return nil, ("unknown mode %q (have: %s)"):format(tostring(mode), table.concat(M.modes, ", "))
  end
  return argv
end

--- @param spec LazydiffSpec
--- @return boolean true when lazydiff has to run inside a git work tree
function M.needs_repo(spec)
  return (spec.mode or "diff") ~= "patch"
end

--- Text after the title prefix: "diff main..dev", "show", "staged".
--- @param spec LazydiffSpec
--- @return string
function M.describe(spec)
  local mode = spec.mode or "diff"
  local parts = { mode }
  if (mode == "diff" or mode == "show") and spec.target and spec.target ~= "" then
    parts[#parts + 1] = spec.target
  elseif mode == "patch" and spec.target and spec.target ~= "" then
    parts[#parts + 1] = vim.fn.fnamemodify(spec.target, ":t")
  end
  return table.concat(parts, " ")
end

--- Two requests with the same key show the same thing.
--- @param spec LazydiffSpec
--- @return string
function M.key(spec)
  return vim.json.encode {
    spec.mode or "diff",
    spec.target or "",
    spec.paths or {},
    spec.cwd or "",
    spec.stdin or "",
  }
end

--- Last `n` non-blank lines of the terminal buffer, with trailing spaces
--- dropped. Used to say why lazydiff exited with an error.
--- @param lines string[]
--- @param n integer
--- @return string[]
function M.tail(lines, n)
  local out = {}
  for _, l in ipairs(lines) do
    local t = l:gsub("%s+$", "")
    if t ~= "" then
      out[#out + 1] = t
    end
  end
  return vim.list_slice(out, math.max(1, #out - n + 1), #out)
end

--- Splits `:Lazydiff main -- a b` into the target and the paths. A second
--- word before `--` is an error: lazydiff takes one target.
--- @param fargs string[]
--- @return string|nil target, string[] paths, string|nil err
function M.parse_cmd_args(fargs)
  local target, paths, after = nil, {}, false
  for _, a in ipairs(fargs) do
    if after then
      paths[#paths + 1] = a
    elseif a == "--" then
      after = true
    elseif target == nil then
      target = a
    else
      return nil, {}, ("one target only, got %q and %q (put paths after --)"):format(target, a)
    end
  end
  return target, paths
end

return M
