# termdock

Terminal panels and floats for Neovim (0.11+), built on native terminal
buffers. No dependencies and no default keymaps.

Purely **vibecoded**, not to be relied on...but it seems to do what I want?

## Concepts

- **Slots:** two panels, `bottom` (horizontal) and `right` (vertical, always
  full height). Each slot holds any number of terminals and shows one at a
  time; the panel's winbar lists them with the current one highlighted.
- **Current terminal of a slot:** the one shown in this tab, else the one last
  used in this tab, else the one used most recently anywhere. `toggle`,
  `focus` and `send` all act on it.
- **Floats:** named terminals in a centered float, toggled by name (default:
  the command). They hide when you leave them, and closing or hiding never
  kills the process. A float whose program exited is recreated on the next
  toggle.
- **Views:** a terminal can be shown in several windows and tabs. Closing a
  window only hides it; `kill` closes all its views.
- **Mode memory:** entering a terminal window brings you back in terminal mode,
  unless you left it scrolled up, then you return in normal mode at the same
  position. Switching terminals inside a panel keeps your current mode.
- **Exit:** a terminal closes when its program exits with 0. On a non-zero exit
  it stays open so you can read the output.

## Setup

With lazy.nvim, from a local directory:

```lua
{
  dir = vim.fn.stdpath("config") .. "/termdock",
  lazy = false, -- cheap to load: setup() only stores the config
  opts = {},
}
```

Default config:

```lua
{
  close_on_exit = true,
  cwd = nil, -- string or function; nil = getcwd()
  bottom = { size = 0.2, cmd = nil }, -- nil cmd = 'shell'
  right = { size = 0.4, cmd = nil }, -- e.g. "claude"
  float = { width = 0.8, height = 0.8, border = "rounded", hide_on_leave = true },
}
```

Sizes up to 1 are fractions of the editor, larger values are absolute.

## Commands and API

`:Term <subcommand>` is a thin wrapper around the Lua API:

| Command | Lua | |
| --- | --- | --- |
| `:Term toggle [slot]` | `toggle(slot)` | show or hide the panel, without moving focus |
| `:Term focus [slot]` | `focus(slot)` | jump to the slot's terminal, or back if already there |
| `:Term back` | `back()` | panel: back to the code window; float: hide it |
| `:Term new [slot] [dir]` | `new(slot, { cmd, cwd, name })` | new terminal in the panel |
| `:Term next` / `prev` / `select N` | `next()` / `prev()` / `select(n)` | switch terminal in the current panel (else bottom) |
| `:Term rename [name]` | `rename(name?)` | rename the current terminal |
| `:Term kill` | `kill()` | kill the current terminal |
| `:Term only` | `only()` | close the other views of the current terminal |
| `:Term float [cmd]` | `float({ name, cmd, cwd, on_exit, close_on_exit, width, height, border, hide_on_leave })` | toggle a float |
| | `send(slot, text, { focus = false })` | send text to the slot's terminal, showing it |

`slot` defaults to `bottom` in commands. `dir` goes through `expand()`, so
`:Term new bottom %:h` opens in the current file's directory. `on_exit` is
called as `on_exit(term, code)` after the window has closed, and
`term.origin_win` is the window the float was opened from.

## Example keymaps

```lua
-- <C-q> leaves terminal mode (keeping <Esc> for programs), a second <C-q>
-- leaves the terminal window
vim.keymap.set("t", "<C-q>", [[<C-\><C-n>]])
vim.api.nvim_create_autocmd("TermOpen", {
  callback = function(ev)
    vim.keymap.set("n", "<C-q>", "<Cmd>Term back<CR>", { buffer = ev.buf })
  end,
})
vim.keymap.set("n", "<Leader>tt", "<Cmd>Term focus bottom<CR>")
vim.keymap.set("n", "<Leader>tl", "<Cmd>Term focus right<CR>")
vim.keymap.set("n", "<Leader>tc", "<Cmd>Term new bottom<CR>")
vim.keymap.set("n", "gig", "<Cmd>Term float lazygit<CR>")
vim.keymap.set("n", "<Leader>r", function()
  require("termdock").send("bottom", "!!\r") -- rerun the last command
end)
vim.keymap.set("v", "<Leader>tl", function()
  local s, e = vim.fn.line("v"), vim.fn.line(".")
  local ref = ("@%s:%d-%d "):format(vim.fn.expand("%:."), math.min(s, e), math.max(s, e))
  vim.cmd("normal! \27")
  require("termdock").send("right", ref, { focus = true })
end)
```

## Limitations

- A terminal shown in windows of different sizes takes the smallest size, so
  TUIs reflow. `:Term only` fixes that, like tmux's `attach -d`.
- Text sent to a terminal that `send` just created may arrive before a
  slow-starting program is ready.
- No session persistence and no per-command status.
