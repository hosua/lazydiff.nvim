--- The only module that touches windows and jobs. It opens the float through
--- popup.nvim, starts lazydiff in a terminal buffer inside it, and runs the
--- clean-up when the process ends or the window goes away.
local args = require "lazydiff.args"
local float = require "popup.float"
local geometry = require "popup.geometry"

local M = {}

--- @class LazydiffModal
--- @field float PopupFloat
--- @field job integer
--- @field key string
--- @field cfg LazydiffConfig
--- @field tmpfile string|nil
--- @field forced boolean|nil closed by close(), so a non-zero exit is expected
--- @field done boolean|nil
local current

local function rect(cfg)
  return geometry.fractional(geometry.env(), cfg.width, cfg.height)
end

--- The user may have staged or edited files inside lazydiff.
local function refresh_outside()
  pcall(vim.cmd.checktime)
  if package.loaded.gitsigns then
    pcall(require("gitsigns").refresh)
  end
end

--- @param st LazydiffModal
--- @param code integer
local function finish(st, code)
  if st.done then
    return
  end
  st.done = true
  if current == st then
    current = nil
  end
  local failure
  if code ~= 0 and not st.forced and vim.api.nvim_buf_is_valid(st.float.buf) then
    failure = args.tail(vim.api.nvim_buf_get_lines(st.float.buf, 0, -1, false), 8)
  end
  pcall(vim.fn.jobstop, st.job)
  float.close(st.float)
  pcall(vim.cmd.stopinsert)
  if st.tmpfile then
    vim.fn.delete(st.tmpfile)
  end
  if failure then
    local why = #failure > 0 and (":\n" .. table.concat(failure, "\n")) or ""
    vim.notify(("lazydiff exited with code %d%s"):format(code, why), vim.log.levels.ERROR)
  end
  refresh_outside()
  vim.api.nvim_exec_autocmds("User", { pattern = "LazydiffClosed", modeline = false, data = { code = code } })
  if st.cfg.on_close then
    local ok, err = pcall(st.cfg.on_close, code)
    if not ok then
      vim.notify("lazydiff: on_close failed: " .. tostring(err), vim.log.levels.ERROR)
    end
  end
end

--- @return boolean
function M.is_open()
  return current ~= nil and float.is_open(current.float)
end

--- Key of the request the open modal shows, nil when none is open.
--- @return string|nil
function M.current_key()
  return M.is_open() and current.key or nil
end

--- Move focus to the open modal and put it in terminal mode.
function M.focus()
  if M.is_open() then
    vim.api.nvim_set_current_win(current.float.win)
    vim.cmd.startinsert()
  end
end

--- @param o { argv: string[], cwd: string|nil, title: string, key: string, cfg: LazydiffConfig, tmpfile: string|nil }
--- @return boolean ok
function M.open(o)
  local title = o.title
  local f = float.open {
    rect = rect(o.cfg),
    title = title,
    border = o.cfg.border,
    filetype = "lazydiff",
  }
  local st = { float = f, key = o.key, cfg = o.cfg, tmpfile = o.tmpfile }
  -- The window can be closed from outside (:close, <C-w>c). That is not a
  -- failure of lazydiff, so the exit code is not reported.
  vim.api.nvim_create_autocmd("WinClosed", {
    pattern = tostring(f.win),
    once = true,
    callback = function()
      st.forced = true
      vim.schedule(function()
        finish(st, -1)
      end)
    end,
  })
  local ok, job = pcall(vim.fn.jobstart, o.argv, {
    term = true,
    cwd = o.cwd,
    on_exit = function(_, code)
      vim.schedule(function()
        finish(st, code)
      end)
    end,
  })
  if not ok or job <= 0 then
    float.close(f)
    if o.tmpfile then
      vim.fn.delete(o.tmpfile)
    end
    vim.notify("lazydiff: could not start " .. table.concat(o.argv, " "), vim.log.levels.ERROR)
    return false
  end
  st.job = job
  current = st
  float.on_resize(f, function()
    float.configure(f, rect(st.cfg), title)
  end)
  vim.api.nvim_create_autocmd("BufEnter", {
    buffer = f.buf,
    callback = function()
      if vim.api.nvim_get_mode().mode ~= "t" then
        vim.cmd.startinsert()
      end
    end,
  })
  vim.cmd.startinsert()
  return true
end

--- Stop lazydiff and close the modal. Returns once the clean-up has run.
function M.close()
  local st = current
  if not st or st.done then
    return
  end
  st.forced = true
  pcall(vim.fn.jobstop, st.job)
  local res = vim.fn.jobwait({ st.job }, 1000)
  finish(st, res[1] or -1)
end

return M
