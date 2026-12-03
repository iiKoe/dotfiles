-- :Term <subcommand> [args], thin wrappers around require("termdock").
-- The module is only loaded when a subcommand runs.
local function td()
  return require("termdock")
end

-- Each handler gets the arguments after the subcommand, both split and raw.
local subcommands = {
  toggle = function(args)
    td().toggle(args[1] or "bottom")
  end,
  focus = function(args)
    td().focus(args[1] or "bottom")
  end,
  back = function()
    td().back()
  end,
  new = function(args)
    td().new(args[1] or "bottom", { cwd = args[2] and vim.fn.expand(args[2]) })
  end,
  next = function()
    td().next()
  end,
  prev = function()
    td().prev()
  end,
  select = function(args)
    td().select(tonumber(args[1]))
  end,
  rename = function(_, raw)
    td().rename(raw)
  end,
  kill = function()
    td().kill()
  end,
  only = function()
    td().only()
  end,
  float = function(_, raw)
    td().float({ cmd = raw })
  end,
}

local names = vim.tbl_keys(subcommands)
table.sort(names)

vim.api.nvim_create_user_command("Term", function(opts)
  local handler = subcommands[opts.fargs[1]]
  if not handler then
    return vim.notify("termdock: unknown subcommand: " .. opts.fargs[1], vim.log.levels.ERROR)
  end
  handler(vim.list_slice(opts.fargs, 2), opts.args:match("^%S+%s+(.-)%s*$"))
end, {
  nargs = "+",
  desc = "Terminal panels and floats (termdock)",
  complete = function(arglead, cmdline)
    local n = #vim.split(cmdline, "%s+")
    local sub = cmdline:match("^%S+%s+(%S+)")
    local items = {}
    if n == 2 then
      items = names
    elseif n == 3 and (sub == "toggle" or sub == "focus" or sub == "new") then
      items = { "bottom", "right" }
    elseif n == 4 and sub == "new" then
      return vim.fn.getcompletion(arglead, "dir")
    end
    return vim.tbl_filter(function(item)
      return vim.startswith(item, arglead)
    end, items)
  end,
})
