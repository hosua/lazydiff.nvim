--- Config: defaults, validation, and the resolved table the rest of the
--- plugin reads. The defaults table below IS the README's config section;
--- keep the two identical.
local M = {}

--- @class LazydiffConfig
--- @field cmd string the lazydiff executable (a name on PATH or a path)
--- @field width number fraction of the editor (<= 1) or columns (> 1)
--- @field height number fraction of the editor (<= 1) or lines (> 1)
--- @field border any any nvim_open_win border; "rounded" by default
--- @field title string prefix of the float title, the mode and target follow it
--- @field on_close fun(code: integer)|nil runs after the modal closes
M.defaults = {
  cmd = "lazydiff",
  width = 0.9,
  height = 0.9,
  border = "rounded",
  title = "lazydiff",
}

--- Keys that are valid but have no default value, so `defaults[k] == nil`
--- must not flag them as typos.
M.optional = { on_close = true }

local resolved

--- Collect "a.b.c" paths present in `user` but absent from `defaults`, so a
--- typo in the user's opts is reported instead of silently ignored.
local function unknown_keys(user, defaults, prefix, out)
  for k, v in pairs(user) do
    local path = prefix .. tostring(k)
    if defaults[k] == nil and not (prefix == "" and M.optional[k]) then
      out[#out + 1] = path
    elseif type(v) == "table" and type(defaults[k]) == "table" and not vim.islist(defaults[k]) then
      unknown_keys(v, defaults[k], path .. ".", out)
    end
  end
  return out
end

--- @param opts table|nil
--- @return LazydiffConfig cfg, string[] unknown
function M.resolve(opts)
  opts = opts or {}
  local unknown = unknown_keys(opts, M.defaults, "", {})
  resolved = vim.tbl_deep_extend("force", vim.deepcopy(M.defaults), opts)
  if #unknown > 0 then
    vim.notify("lazydiff: unknown config key(s): " .. table.concat(unknown, ", "), vim.log.levels.WARN)
  end
  return resolved, unknown
end

--- @return LazydiffConfig
function M.get()
  return resolved or M.resolve()
end

return M
