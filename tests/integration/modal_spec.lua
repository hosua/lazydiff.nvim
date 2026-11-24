-- Runs the fake lazydiff (tests/bin/lazydiff) in the real modal, inside a
-- scratch git repo under a throwaway directory.
local real = vim.fn.expand "~/.local/share/nvim"
assert(not vim.startswith(vim.fn.stdpath "data", real), "refusing to run against real data")

local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:gsub("^@", ""), ":p:h:h:h")
local ld = require "lazydiff"

local function sh(cwd, ...)
  local out = vim.fn.system(vim.list_extend({ "git", "-C", cwd }, { ... }))
  assert(vim.v.shell_error == 0, out)
end

local repo, log
local notified, closed

local function wait(cond, ms)
  return vim.wait(ms or 3000, cond, 20)
end

local function press(keys)
  vim.api.nvim_chan_send(vim.bo.channel, keys)
end

describe("modal", function()
  before_each(function()
    vim.env.PATH = root .. "/tests/bin:" .. vim.env.PATH
    repo = vim.fn.tempname()
    vim.fn.mkdir(repo, "p")
    sh(repo, "init", "-q", "-b", "main")
    sh(repo, "config", "user.email", "t@t")
    sh(repo, "config", "user.name", "t")
    vim.fn.writefile({ "a" }, repo .. "/f")
    sh(repo, "add", "f")
    sh(repo, "commit", "-qm", "a")
    log = vim.fn.tempname()
    vim.env.FAKE_LAZYDIFF_LOG = log
    vim.env.FAKE_LAZYDIFF_FAIL = nil
    ld.setup {}
    notified = {}
    vim.notify = function(msg, level)
      notified[#notified + 1] = { msg = msg, level = level }
    end
    closed = {}
    vim.api.nvim_create_autocmd("User", {
      pattern = "LazydiffClosed",
      callback = function(a)
        closed[#closed + 1] = a.data.code
      end,
    })
  end)

  after_each(function()
    ld.close()
    vim.api.nvim_clear_autocmds { event = "User", pattern = "LazydiffClosed" }
    vim.fn.delete(repo, "rf")
  end)

  it("opens a bordered float about 90% of the editor and runs the command", function()
    assert.is_true(ld.diff("main..dev", { "f" }, repo))
    assert.is_true(ld.is_open())
    local cfg = vim.api.nvim_win_get_config(0)
    assert.equals("editor", cfg.relative)
    assert.equals("terminal", vim.bo.buftype)
    assert.is_true(cfg.width >= math.floor(vim.o.columns * 0.9) - 1)
    assert.is_truthy(cfg.border)
    assert.is_true(wait(function()
      return vim.fn.filereadable(log) == 1
    end))
    local lines = vim.fn.readfile(log)
    assert.equals("argv: [diff] [main..dev] [--] [f]", lines[1])
    local cwd = lines[2]:gsub("^cwd: ", "")
    assert.equals(vim.uv.fs_realpath(repo), vim.uv.fs_realpath(cwd))
  end)

  it("closes when the process exits, fires the event and calls on_close", function()
    local got
    ld.setup {
      on_close = function(code)
        got = code
      end,
    }
    ld.show("HEAD", repo)
    assert.is_true(wait(function()
      return vim.fn.filereadable(log) == 1
    end))
    press "q"
    assert.is_true(wait(function()
      return not ld.is_open()
    end))
    assert.is_true(wait(function()
      return #closed == 1
    end))
    assert.same({ 0 }, closed)
    assert.equals(0, got)
    assert.same({}, notified)
  end)

  it("focuses the existing modal for the same request", function()
    ld.staged(repo)
    local win = vim.api.nvim_get_current_win()
    vim.cmd "wincmd p"
    ld.staged(repo)
    assert.equals(win, vim.api.nvim_get_current_win())
    assert.equals(1, #vim.tbl_filter(function(w)
      return vim.api.nvim_win_get_config(w).relative ~= ""
    end, vim.api.nvim_list_wins()))
  end)

  it("replaces the modal when the request differs", function()
    ld.diff("a", nil, repo)
    local first = vim.api.nvim_get_current_win()
    ld.show("HEAD", repo)
    assert.is_false(vim.api.nvim_win_is_valid(first))
    assert.is_true(ld.is_open())
    assert.is_true(wait(function()
      return vim.fn.filereadable(log) == 1 and vim.fn.readfile(log)[1] == "argv: [show] [HEAD]"
    end))
  end)

  it("close() ends the modal without an error message", function()
    ld.branch(repo)
    ld.close()
    assert.is_false(ld.is_open())
    assert.equals(1, #closed)
    assert.same({}, notified)
  end)

  it("toggle closes an open modal and opens a closed one", function()
    assert.is_true(ld.toggle { mode = "worktree", cwd = repo })
    assert.is_true(ld.is_open())
    ld.toggle()
    assert.is_false(ld.is_open())
  end)

  it("resizes with the editor", function()
    ld.worktree(repo)
    local before = vim.api.nvim_win_get_config(0).width
    local cols = vim.o.columns
    vim.o.columns = cols - 30
    vim.api.nvim_exec_autocmds("VimResized", {})
    assert.is_true(vim.api.nvim_win_get_config(0).width < before)
    vim.o.columns = cols
  end)

  it("reports a failing lazydiff with its last output lines", function()
    vim.env.FAKE_LAZYDIFF_FAIL = "3"
    ld.diff("nope", nil, repo)
    assert.is_true(wait(function()
      return #notified > 0
    end))
    assert.equals(vim.log.levels.ERROR, notified[1].level)
    assert.matches("code 3", notified[1].msg)
    assert.matches("bad revision", notified[1].msg)
    assert.same({ 3 }, closed)
  end)

  it("says why when the directory is not a git repo", function()
    local plain = vim.fn.tempname()
    vim.fn.mkdir(plain, "p")
    assert.is_false(ld.diff(nil, nil, plain))
    assert.matches("not inside a git repository", notified[1].msg)
    assert.is_false(ld.is_open())
    vim.fn.delete(plain, "rf")
  end)

  it("says why when lazydiff is missing", function()
    ld.setup { cmd = "lazydiff-does-not-exist" }
    assert.is_false(ld.diff(nil, nil, repo))
    assert.matches("not executable", notified[1].msg)
    assert.matches("checkhealth lazydiff", notified[1].msg)
  end)

  it("hands patch text over as a temporary file and removes it", function()
    local text = "diff --git a/f b/f\n"
    assert.is_true(ld.patch(text, repo))
    assert.is_true(wait(function()
      return vim.fn.filereadable(log) == 1
    end))
    local path = vim.fn.readfile(log)[1]:match "%[patch%] %[(.-)%]"
    assert.is_truthy(path)
    assert.same({ "diff --git a/f b/f" }, vim.fn.readfile(path))
    ld.close()
    assert.equals(0, vim.fn.filereadable(path))
  end)

  it("takes a patch file path and needs no repo for it", function()
    local file = vim.fn.tempname() .. ".patch"
    vim.fn.writefile({ "x" }, file)
    assert.is_true(ld.patch(file, vim.fn.tempname() and "/tmp"))
    assert.is_true(wait(function()
      return vim.fn.filereadable(log) == 1
    end))
    assert.equals("argv: [patch] [" .. file .. "]", vim.fn.readfile(log)[1])
    vim.fn.delete(file)
  end)

  it("refuses a target that looks like a flag", function()
    assert.is_false(ld.diff("--output=x", nil, repo))
    assert.matches("must not start with", notified[1].msg)
  end)
end)

describe("health", function()
  it("reports the lazydiff version from the fake", function()
    vim.env.PATH = root .. "/tests/bin:" .. vim.env.PATH
    local lines = {}
    local h = vim.health
    local saved = { start = h.start, ok = h.ok, info = h.info, warn = h.warn, error = h.error }
    for k in pairs(saved) do
      h[k] = function(msg)
        lines[#lines + 1] = k .. " " .. msg
      end
    end
    ld.setup {}
    require("lazydiff.health").check()
    for k, v in pairs(saved) do
      h[k] = v
    end
    assert.is_truthy(vim.tbl_contains(lines, "ok lazydiff version lazydiff 9.9.9-fake"))
  end)
end)
