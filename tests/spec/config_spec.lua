local config = require "lazydiff.config"

describe("config", function()
  it("resolves defaults with no opts", function()
    local cfg, unknown = config.resolve()
    assert.same(config.defaults, cfg)
    assert.same({}, unknown)
  end)

  it("reports unknown keys instead of ignoring them", function()
    local notify = vim.notify
    vim.notify = function() end
    local _, unknown = config.resolve { widht = 0.5 }
    vim.notify = notify
    assert.same({ "widht" }, unknown)
  end)

  it("accepts on_close although it has no default", function()
    local fn = function() end
    local cfg, unknown = config.resolve { on_close = fn }
    assert.same({}, unknown)
    assert.equals(fn, cfg.on_close)
  end)

  it("is safe to call twice", function()
    config.resolve { width = 0.5 }
    local cfg = config.resolve { height = 0.6 }
    assert.equals(0.9, cfg.width)
    assert.equals(0.6, cfg.height)
  end)

  it("does not mutate the defaults table", function()
    local before = vim.deepcopy(config.defaults)
    config.resolve { width = 0.3 }
    assert.same(before, config.defaults)
  end)
end)
