local args = require "lazydiff.args"

describe("args.build", function()
  it("defaults to a plain diff", function()
    assert.same({ "lazydiff", "diff" }, args.build("lazydiff", {}))
  end)

  it("passes ranges and branches through as one target", function()
    assert.same({ "ld", "diff", "a..b" }, args.build("ld", { mode = "diff", target = "a..b" }))
    assert.same({ "ld", "diff", "a...b" }, args.build("ld", { target = "a...b" }))
    assert.same({ "ld", "diff", "main" }, args.build("ld", { target = "main" }))
  end)

  it("adds paths after --", function()
    assert.same(
      { "ld", "diff", "main", "--", "a.lua", "b c.lua" },
      args.build("ld", { target = "main", paths = { "a.lua", "b c.lua" } })
    )
    assert.same({ "ld", "diff", "--", "a.lua" }, args.build("ld", { paths = { "a.lua" } }))
  end)

  it("builds staged, show, branch and worktree", function()
    assert.same({ "ld", "diff", "--staged" }, args.build("ld", { mode = "staged" }))
    assert.same({ "ld", "show" }, args.build("ld", { mode = "show" }))
    assert.same({ "ld", "show", "HEAD~2" }, args.build("ld", { mode = "show", target = "HEAD~2" }))
    assert.same({ "ld", "--branch" }, args.build("ld", { mode = "branch" }))
    assert.same({ "ld", "--worktree" }, args.build("ld", { mode = "worktree" }))
  end)

  it("builds patch from a file or from a temp file", function()
    assert.same({ "ld", "patch", "x.patch" }, args.build("ld", { mode = "patch", target = "x.patch" }))
    assert.same({ "ld", "patch", "/tmp/t" }, args.build("ld", { mode = "patch", stdin = "diff" }, "/tmp/t"))
    local argv, err = args.build("ld", { mode = "patch" })
    assert.is_nil(argv)
    assert.matches("patch needs", err)
  end)

  it("refuses a target that looks like a flag", function()
    local argv, err = args.build("ld", { target = "--output=/etc/x" })
    assert.is_nil(argv)
    assert.matches("must not start with", err)
    assert.is_nil((args.build("ld", { mode = "show", target = "-p" })))
  end)

  it("refuses an unknown mode", function()
    local argv, err = args.build("ld", { mode = "blame" })
    assert.is_nil(argv)
    assert.matches("unknown mode", err)
  end)
end)

describe("args helpers", function()
  it("describes a request for the title", function()
    assert.equals("diff main..dev", args.describe { target = "main..dev" })
    assert.equals("staged", args.describe { mode = "staged" })
    assert.equals("show", args.describe { mode = "show" })
    assert.equals("patch x.patch", args.describe { mode = "patch", target = "/a/b/x.patch" })
  end)

  it("keys equal requests the same and different ones apart", function()
    assert.equals(args.key { target = "a" }, args.key { mode = "diff", target = "a" })
    assert.not_equals(args.key { target = "a" }, args.key { target = "b" })
    assert.not_equals(args.key { target = "a" }, args.key { target = "a", cwd = "/x" })
  end)

  it("needs a repo for everything but patch", function()
    assert.is_true(args.needs_repo { mode = "branch" })
    assert.is_false(args.needs_repo { mode = "patch" })
  end)

  it("keeps the last non-blank lines", function()
    assert.same({ "b", "c" }, args.tail({ "a", "", "b  ", "", "c", "  " }, 2))
    assert.same({ "a" }, args.tail({ "a", "" }, 5))
    assert.same({}, args.tail({ "", " " }, 3))
  end)

  it("splits command arguments at --", function()
    local t, p = args.parse_cmd_args { "main", "--", "a", "b" }
    assert.equals("main", t)
    assert.same({ "a", "b" }, p)
    t, p = args.parse_cmd_args {}
    assert.is_nil(t)
    assert.same({}, p)
    t, p = args.parse_cmd_args { "--", "a" }
    assert.is_nil(t)
    assert.same({ "a" }, p)
    local _, _, err = args.parse_cmd_args { "a", "b" }
    assert.matches("one target only", err)
  end)
end)
