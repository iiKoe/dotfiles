-- termdock: terminal panels and floats on top of native terminal buffers.
-- See ARCHITECTURE.md for the design.
local api = vim.api

local M = {}

local config = {
  close_on_exit = true,
  cwd = nil, -- string or function; nil = getcwd()
  bottom = { size = 0.2, cmd = nil }, -- nil cmd = 'shell'
  right = { size = 0.4, cmd = nil },
  float = { width = 0.8, height = 0.8, border = "rounded", hide_on_leave = true },
}

local by_buf = {} -- buffer -> terminal
local floats = {} -- name -> terminal
-- Per slot: terminals in creation order and most recently used first.
local slots = {
  bottom = { terms = {}, mru = {} },
  right = { terms = {}, mru = {} },
}
local group
local forget, destroy

local function notify(msg, level)
  vim.notify("termdock: " .. msg, level or vim.log.levels.WARN)
end

local function index_of(list, value)
  for i, v in ipairs(list) do
    if v == value then
      return i
    end
  end
end

local function remove(list, value)
  local i = index_of(list, value)
  if i then
    table.remove(list, i)
  end
  return i
end

-- Values up to 1 are fractions of `total`, larger values are absolute.
local function dim(value, total)
  return math.max(1, math.floor(value <= 1 and total * value or value))
end

local function redraw()
  vim.cmd.redrawstatus({ bang = true })
end

local function is_float(win)
  return api.nvim_win_get_config(win).relative ~= ""
end

local function in_tab(win)
  return api.nvim_win_is_valid(win) and api.nvim_win_get_tabpage(win) == api.nvim_get_current_tabpage()
end

local function panel_win(slot)
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if vim.w[win].termdock_slot == slot then
      return win
    end
  end
end

local function is_code_win(win)
  return in_tab(win)
    and not is_float(win)
    and not vim.w[win].termdock_slot
    and vim.bo[api.nvim_win_get_buf(win)].buftype ~= "terminal"
end

local function code_win()
  local back = vim.t.termdock_back
  if back and is_code_win(back) then
    return back
  end
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if is_code_win(win) then
      return win
    end
  end
end

-- Neovim can't close the last window of a tab page, so such views stay open.
local function close_win(win)
  local splits = vim.tbl_filter(function(w)
    return not is_float(w)
  end, api.nvim_tabpage_list_wins(api.nvim_win_get_tabpage(win)))
  if is_float(win) or #splits > 1 then
    api.nvim_win_close(win, false)
  end
end

-- Moves focus out of `t` to where the user came from.
local function leave(t)
  local win = t.slot == "float" and t.origin_win
  if not (win and in_tab(win)) then
    win = code_win()
  end
  if win then
    api.nvim_set_current_win(win)
  end
end

-- The slot's current terminal: shown in this tab, else this tab's last used,
-- else the slot's most recently used.
local function current(slot)
  local win = panel_win(slot)
  local t = win and by_buf[api.nvim_win_get_buf(win)]
  if t and t.slot == slot then
    return t
  end
  return by_buf[vim.t["termdock_" .. slot]] or slots[slot].mru[1]
end

local function touch(t)
  if t.slot == "float" then
    return
  end
  local mru = slots[t.slot].mru
  remove(mru, t)
  table.insert(mru, 1, t)
  vim.t["termdock_" .. t.slot] = t.buf
end

-- Scrolled up means the user was reading output: come back in normal mode.
-- The view is kept because a new window (re-shown panel, float) would not
-- restore the exact scroll position.
local function save_mode(t)
  t.mode = vim.fn.line("w$") < vim.fn.line("$") and "n" or "t"
  t.view = t.mode == "n" and vim.fn.winsaveview() or nil
end

local function restore(t)
  if t.mode == "t" and api.nvim_get_current_buf() == t.buf then
    vim.cmd.startinsert()
  end
end

local function restore_view(t, win)
  if t.mode == "n" and t.view then
    api.nvim_win_call(win, function()
      vim.fn.winrestview(t.view)
    end)
  end
end

-- Window options are partly per buffer ('winbar' is global-local), so they
-- are applied again whenever a panel shows another buffer.
local function style_panel(win)
  local wo = vim.wo[win]
  wo[vim.w[win].termdock_slot == "right" and "winfixwidth" or "winfixheight"] = true
  wo.number = false
  wo.relativenumber = false
  wo.signcolumn = "no"
  wo.winbar = "%!v:lua.require'termdock'.winbar()"
end

local function set_panel_buf(win, buf)
  api.nvim_win_set_buf(win, buf)
  style_panel(win)
end

local function open_panel(slot, buf, enter)
  local right = slot == "right"
  local size = slots[slot].size or dim(config[slot].size, right and vim.o.columns or vim.o.lines)
  local win = api.nvim_open_win(buf, enter, {
    split = right and "right" or "below",
    win = -1,
    width = right and size or nil,
    height = not right and size or nil,
  })
  vim.w[win].termdock_slot = slot
  style_panel(win)
  local rwin = not right and panel_win("right")
  if rwin then
    -- The editor-level bottom split spans the right panel; move it back to
    -- full height.
    local width = api.nvim_win_get_width(rwin)
    api.nvim_win_call(rwin, function()
      local view = vim.fn.winsaveview()
      vim.cmd.wincmd("L")
      api.nvim_win_set_width(rwin, width)
      vim.fn.winrestview(view)
    end)
    api.nvim_win_set_height(win, size)
  end
  return win
end

-- Shows `t` in its slot's panel in this tab, opening the panel if needed.
local function show(t, enter)
  local win = panel_win(t.slot)
  if not win then
    win = open_panel(t.slot, t.buf, enter)
    restore_view(t, win)
    return win
  end
  if api.nvim_win_get_buf(win) ~= t.buf then
    set_panel_buf(win, t.buf)
  end
  if enter then
    api.nvim_set_current_win(win)
  end
  return win
end

local function float_config(t)
  local o = t.float
  local lines = vim.o.lines - vim.o.cmdheight
  local width = dim(o.width, vim.o.columns)
  local height = dim(o.height, lines)
  local cfg = {
    relative = "editor",
    width = width,
    height = height,
    row = math.max(0, math.floor((lines - height) / 2) - 1),
    col = math.max(0, math.floor((vim.o.columns - width) / 2) - 1),
    border = o.border,
  }
  if o.border ~= "none" then
    cfg.title = " " .. t.name .. " "
    cfg.title_pos = "center"
  end
  return cfg
end

local function float_win(t)
  for _, win in ipairs(vim.fn.win_findbuf(t.buf)) do
    if is_float(win) and in_tab(win) then
      return win
    end
  end
end

local function open_float(t)
  t.origin_win = api.nvim_get_current_win()
  local win = api.nvim_open_win(t.buf, true, vim.tbl_extend("force", float_config(t), { style = "minimal" }))
  restore_view(t, win)
  return win
end

local function hide_float(t, win)
  if win == api.nvim_get_current_win() then
    leave(t)
  end
  if api.nvim_win_is_valid(win) then
    api.nvim_win_close(win, false)
  end
end

local function setup_autocmds()
  group = api.nvim_create_augroup("termdock", { clear = true })

  api.nvim_create_autocmd({ "WinLeave", "BufLeave" }, {
    group = group,
    callback = function(ev)
      local win = api.nvim_get_current_win()
      local t = by_buf[ev.buf]
      if not t then
        if ev.event == "WinLeave" and is_code_win(win) then
          vim.t.termdock_back = win
        end
        return
      end
      save_mode(t)
      if ev.event == "WinLeave" and t.slot == "float" and t.float.hide_on_leave and is_float(win) then
        -- Closing a window inside WinLeave is not allowed.
        vim.schedule(function()
          if api.nvim_win_is_valid(win) and win ~= api.nvim_get_current_win() then
            api.nvim_win_close(win, false)
          end
        end)
      end
    end,
  })

  -- Not BufEnter (cycling keeps the current mode) and not BufWinEnter (fires
  -- when send() opens a panel without focus).
  api.nvim_create_autocmd("WinEnter", {
    group = group,
    callback = function(ev)
      local t = by_buf[ev.buf]
      if t and vim.bo[ev.buf].buftype == "terminal" then
        touch(t)
        restore(t)
      end
    end,
  })

  -- Buffers deleted outside termdock (:bd!, a key press after the process exited).
  api.nvim_create_autocmd("BufWipeout", {
    group = group,
    callback = function(ev)
      local t = by_buf[ev.buf]
      if t then
        forget(t)
        vim.schedule(redraw)
      end
    end,
  })

  api.nvim_create_autocmd("VimResized", {
    group = group,
    callback = function()
      for _, t in pairs(floats) do
        for _, win in ipairs(vim.fn.win_findbuf(t.buf)) do
          if is_float(win) then
            api.nvim_win_set_config(win, float_config(t))
          end
        end
      end
    end,
  })
end

local function create(slot, opts)
  if not group then
    setup_autocmds()
  end
  local cmd = opts.cmd or config[slot].cmd or vim.o.shell
  local cwd = opts.cwd or config.cwd
  if type(cwd) == "function" then
    cwd = cwd()
  end
  cwd = (cwd and cwd ~= "") and vim.fs.abspath(cwd) or vim.fn.getcwd()
  if vim.fn.isdirectory(cwd) == 0 then
    return notify("not a directory: " .. cwd, vim.log.levels.ERROR)
  end
  local close_on_exit = opts.close_on_exit
  if close_on_exit == nil then
    close_on_exit = config.close_on_exit
  end
  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "hide"
  local t = {
    name = opts.name or vim.fs.basename(type(cmd) == "table" and cmd[1] or cmd:match("%S+") or cmd),
    buf = buf,
    cmd = cmd,
    cwd = cwd,
    slot = slot,
    mode = "t",
    on_exit = opts.on_exit,
    close_on_exit = close_on_exit,
  }
  by_buf[buf] = t
  return t
end

-- Turns the (empty) buffer of `t`, shown in `win`, into the terminal.
local function start(t, win)
  local ok, err = pcall(api.nvim_win_call, win, function()
    t.job = vim.fn.jobstart(t.cmd, {
      term = true,
      cwd = t.cwd,
      on_exit = function(_, code)
        t.code = code
        vim.schedule(function()
          if t.close_on_exit and code == 0 then
            destroy(t)
          end
          if t.on_exit then
            t.on_exit(t, code)
          end
        end)
      end,
    })
  end)
  if not ok then
    destroy(t)
    notify(err:match("[^\n]*"), vim.log.levels.ERROR)
  end
  return ok
end

local function spawn(slot, opts, enter)
  local t = create(slot, opts)
  if not t then
    return
  end
  table.insert(slots[slot].terms, t)
  if not start(t, show(t, enter)) then
    return
  end
  touch(t)
  if enter then
    vim.cmd.startinsert()
  end
  redraw()
  return t
end

-- Removes `t` from the registry. Returns the terminal its panels show next.
function forget(t)
  by_buf[t.buf] = nil
  if t.slot == "float" then
    if floats[t.name] == t then
      floats[t.name] = nil
    end
    return
  end
  local list = slots[t.slot].terms
  local i = remove(list, t)
  remove(slots[t.slot].mru, t)
  return list[i] or list[i - 1]
end

-- Deleting the buffer stops the job. Removing `t` from the registry first
-- makes the resulting on_exit and BufWipeout no-ops.
function destroy(t)
  if by_buf[t.buf] ~= t then
    return
  end
  local nxt = forget(t)
  for _, win in ipairs(vim.fn.win_findbuf(t.buf)) do
    if nxt and vim.w[win].termdock_slot then
      set_panel_buf(win, nxt.buf)
    else
      if win == api.nvim_get_current_win() then
        leave(t)
      end
      close_win(win)
    end
  end
  if api.nvim_buf_is_valid(t.buf) then
    api.nvim_buf_delete(t.buf, { force = true })
  end
  redraw()
end

local function check_slot(slot)
  if slots[slot] then
    return true
  end
  notify("unknown slot: " .. tostring(slot), vim.log.levels.ERROR)
end

local function cycle(pick)
  local slot = vim.w.termdock_slot or "bottom"
  local list = slots[slot].terms
  if #list == 0 then
    return
  end
  local cur = current(slot)
  local t = list[pick(cur and index_of(list, cur) or 1, #list)]
  if not t then
    return notify("no such terminal")
  end
  show(t, false)
  touch(t)
  redraw()
end

function M.setup(opts)
  config = vim.tbl_deep_extend("force", config, opts or {})
end

function M.toggle(slot)
  if not check_slot(slot) then
    return
  end
  local win = panel_win(slot)
  if not win then
    local t = current(slot)
    if not t then
      return spawn(slot, {}, false)
    end
    show(t, false)
    return touch(t)
  end
  slots[slot].size = slot == "right" and api.nvim_win_get_width(win) or api.nvim_win_get_height(win)
  if win == api.nvim_get_current_win() then
    M.back()
  end
  close_win(win)
end

function M.focus(slot)
  if not check_slot(slot) then
    return
  end
  local win = panel_win(slot)
  if win and win == api.nvim_get_current_win() then
    return M.back()
  end
  local t = current(slot)
  if not t then
    return spawn(slot, {}, true)
  end
  show(t, true)
  touch(t)
  restore(t)
end

function M.back()
  local win = api.nvim_get_current_win()
  local t = by_buf[api.nvim_get_current_buf()]
  if t and t.slot == "float" and is_float(win) then
    return hide_float(t, win)
  end
  local target = not is_code_win(win) and code_win()
  if target then
    api.nvim_set_current_win(target)
  end
end

function M.new(slot, opts)
  if check_slot(slot) then
    return spawn(slot, opts or {}, true)
  end
end

function M.next()
  cycle(function(i, n)
    return i % n + 1
  end)
end

function M.prev()
  cycle(function(i, n)
    return (i - 2) % n + 1
  end)
end

function M.select(n)
  cycle(function()
    return n
  end)
end

function M.rename(name)
  local t = by_buf[api.nvim_get_current_buf()]
  if not t or t.slot == "float" then
    return notify("not a panel terminal")
  end
  local function set(new)
    if new and new ~= "" then
      t.name = new
      redraw()
    end
  end
  if name then
    return set(name)
  end
  vim.ui.input({ prompt = "Terminal name: ", default = t.name }, set)
end

function M.kill()
  local t = by_buf[api.nvim_get_current_buf()]
  if not t then
    return notify("no terminal to kill")
  end
  destroy(t)
end

function M.only()
  local buf = api.nvim_get_current_buf()
  if vim.bo[buf].buftype ~= "terminal" then
    return notify("not a terminal")
  end
  local cur = api.nvim_get_current_win()
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    if win ~= cur then
      close_win(win)
    end
  end
end

function M.send(slot, text, opts)
  if not check_slot(slot) then
    return
  end
  local t = current(slot) or spawn(slot, {}, false)
  if not t then
    return
  end
  if t.code then
    return notify("terminal " .. t.name .. " has exited")
  end
  show(t, false)
  touch(t)
  vim.fn.chansend(t.job, text)
  -- A cursor on the last line makes the window follow the output.
  t.mode = "t"
  for _, win in ipairs(vim.fn.win_findbuf(t.buf)) do
    api.nvim_win_set_cursor(win, { api.nvim_buf_line_count(t.buf), 0 })
  end
  if opts and opts.focus then
    show(t, true)
    restore(t)
  end
end

function M.float(opts)
  opts = opts or {}
  local cmd = opts.cmd or vim.o.shell
  local name = opts.name or (type(cmd) == "table" and table.concat(cmd, " ") or cmd)
  local t = floats[name]
  if t then
    local win = float_win(t)
    if win then
      return hide_float(t, win)
    end
    if not t.code then
      open_float(t)
      return restore(t)
    end
    destroy(t)
  end
  t = create("float", vim.tbl_extend("force", opts, { cmd = cmd, name = name }))
  if not t then
    return
  end
  t.float = vim.tbl_extend("force", config.float, {
    width = opts.width,
    height = opts.height,
    border = opts.border,
    hide_on_leave = opts.hide_on_leave,
  })
  floats[name] = t
  if start(t, open_float(t)) then
    vim.cmd.startinsert()
    return t
  end
end

-- Winbar of the panel windows: the slot's terminals, current one highlighted.
function M.winbar()
  local win = vim.g.statusline_winid
  local slot = vim.w[win].termdock_slot
  local cur = by_buf[api.nvim_win_get_buf(win)]
  if not slot or not cur then
    return ""
  end
  local parts = {}
  for i, t in ipairs(slots[slot].terms) do
    local name = t.name:gsub("%%", "%%%%")
    parts[#parts + 1] = (t == cur and "%#TabLineSel#" or "%#TabLine#") .. " " .. i .. " " .. name .. " "
  end
  return table.concat(parts) .. "%#TabLineFill#"
end

return M
