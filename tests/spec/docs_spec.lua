local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:gsub("^@", ""), ":p:h:h:h")
local config = require "lazydiff.config"

describe("docs", function()
  it("README default config block equals config.defaults", function()
    local text = table.concat(vim.fn.readfile(root .. "/README.md"), "\n")
    local block = text:match 'require%("lazydiff"%)%.setup {\n(.-)\n}\n```'
    assert.is_truthy(block, "config block not found in README")
    local tbl = assert(loadstring("return {\n" .. block .. "\n}"))()
    assert.same(config.defaults, tbl)
  end)

  it("every command is documented in the README and the help file", function()
    local readme = table.concat(vim.fn.readfile(root .. "/README.md"), "\n")
    local help = table.concat(vim.fn.readfile(root .. "/doc/lazydiff.txt"), "\n")
    for _, c in ipairs {
      "Lazydiff",
      "LazydiffShow",
      "LazydiffStaged",
      "LazydiffBranch",
      "LazydiffWorktree",
      "LazydiffClose",
    } do
      assert.equals(2, vim.fn.exists(":" .. c), c .. " is not defined")
      assert.is_truthy(readme:find(":" .. c, 1, true), c .. " missing from README")
      assert.is_truthy(help:find("*:" .. c .. "*", 1, true), c .. " missing from doc")
    end
  end)

  it("the help file builds tags", function()
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir, "p")
    vim.fn.writefile(vim.fn.readfile(root .. "/doc/lazydiff.txt"), dir .. "/lazydiff.txt")
    vim.cmd("helptags " .. vim.fn.fnameescape(dir))
    assert.equals(1, vim.fn.filereadable(dir .. "/tags"))
    vim.fn.delete(dir, "rf")
  end)
end)
