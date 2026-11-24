-- One run against the real lazydiff binary, when it is installed. It needs a
-- pty, which headless nvim's terminal provides.
local real = vim.fn.expand "~/.local/share/nvim"
assert(not vim.startswith(vim.fn.stdpath "data", real), "refusing to run against real data")

local ld = require "lazydiff"

describe("real lazydiff", function()
  if vim.fn.executable "lazydiff" ~= 1 then
    pending "lazydiff is not installed"
    return
  end

  it("opens a work tree diff and quits on Ctrl-C", function()
    local repo = vim.fn.tempname()
    vim.fn.mkdir(repo, "p")
    local function git(...)
      vim.fn.system(vim.list_extend({ "git", "-C", repo }, { ... }))
    end
    git("init", "-q", "-b", "main")
    git("config", "user.email", "t@t")
    git("config", "user.name", "t")
    vim.fn.writefile({ "one" }, repo .. "/f.txt")
    git("add", "f.txt")
    git("commit", "-qm", "one")
    vim.fn.writefile({ "one", "two" }, repo .. "/f.txt")

    local code
    vim.api.nvim_create_autocmd("User", {
      pattern = "LazydiffClosed",
      once = true,
      callback = function(a)
        code = a.data.code
      end,
    })
    ld.setup {}
    assert.is_true(ld.worktree(repo))
    -- Give the TUI time to draw its first frame before the key arrives.
    vim.wait(1500, function()
      return false
    end, 50)
    assert.is_true(ld.is_open())
    vim.api.nvim_chan_send(vim.bo.channel, "\3")
    assert.is_true(vim.wait(5000, function()
      return code ~= nil
    end, 50))
    assert.is_false(ld.is_open())
    assert.equals(0, code)
    vim.fn.delete(repo, "rf")
  end)
end)
