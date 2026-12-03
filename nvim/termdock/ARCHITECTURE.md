# termdock architecture

All logic is in `lua/termdock/init.lua`. `plugin/termdock.lua` defines `:Term`,
which only requires the module when run. `setup()` stores the config; the
autocmds are created with the first terminal.

Update this file with every change to the data model, autocmds or flows.

## Data model

A terminal is a buffer plus a job:

```lua
{
  name, buf, job, cmd, cwd,
  slot = "bottom" | "right" | "float",
  mode = "t" | "n", view, -- mode memory
  code,                   -- exit code, once exited
  on_exit, close_on_exit,
  float, origin_win,      -- floats only
}
```

- `by_buf` and `floats` (by name) index the records; the buffer identifies a
  terminal.
- `slots[slot]`: `terms` in creation order (winbar order), `mru` (most recent
  first) and the panel `size` saved when `toggle` hides it.
- `t:termdock_<slot>`: the buffer of this tab's last-used terminal of the slot.
- `t:termdock_back`: the code window to return to.
- `w:termdock_slot`: marks panel windows.

Views are not stored: they are the windows showing the buffer
(`win_findbuf`). A code window showing a terminal is not a panel. Buffers are
unlisted with `bufhidden=hide`, so closing a window never kills the job.

A **code window** is a non-float, non-panel window in this tab without a
terminal buffer.

## Target rule

`current(slot)` picks the terminal for `toggle`, `focus` and `send`:

1. the one shown in the slot's panel in this tab,
2. else `t:termdock_<slot>`,
3. else the slot's MRU.

`touch()` marks a terminal as used: on create, on entering it, and on cycling
to it.

## Mode memory

On leave, the mode is `"n"` if the window is scrolled up
(`line("w$") < line("$")`), else `"t"`. For `"n"` the view is saved too, since a
new window (re-shown panel, float) doesn't restore the exact scroll position.

Entering a terminal window restores the mode (`startinsert` for `"t"`).
Cycling inside a panel doesn't, so you keep your current mode. `new` always
starts in terminal mode.

## Autocmds

- `WinLeave`/`BufLeave` (terminal): save the mode. `BufLeave` covers cycling.
- `WinLeave` (code window): set `t:termdock_back`.
- `WinLeave` (float, `hide_on_leave`): close it, scheduled, because closing a
  window inside `WinLeave` isn't allowed.
- `WinEnter` (terminal): `touch` and restore the mode. Not `BufEnter` (would
  restore when cycling) or `BufWinEnter` (fires when `send` opens a panel
  without focus).
- `BufWipeout`: forget terminals deleted outside termdock (`:bd!`, a key
  press on an exited terminal).
- `VimResized`: re-layout visible floats.

## Flows

- **Create:** make the record and an empty buffer, show it in the panel, then
  run `jobstart(cmd, { term = true })` in that window via `nvim_win_call`
  (which doesn't fire `WinEnter`).
- **Toggle:** if the panel is visible, save its size, leave it if focused and
  close it. Otherwise show `current(slot)` without focus, creating one if
  empty.
- **Focus:** from inside the panel, go back. Otherwise show and enter
  `current(slot)` and restore its mode, creating one if empty.
- **Back:** from a float, hide it and return to `origin_win`. Elsewhere, go to
  the code window.
- **Cycle:** swap the buffer in the current panel (else the bottom one).
- **Send:** show `current(slot)` without focus (creating one if empty),
  `chansend`, move every view's cursor to the last line so it follows the
  output, and set mode `"t"`. With `focus`, enter it.
- **Exit:** with `close_on_exit` and code 0, destroy; otherwise keep the native
  "[Process exited N]". The user's `on_exit(term, code)` runs after that.
- **Destroy (kill, exit):** panels switch to the next terminal in the slot,
  other views close, then the buffer is deleted, which stops the job. The record
  is forgotten first, so the resulting `on_exit` and `BufWipeout` are no-ops.
- **Float:** keyed by name. Visible: hide. Hidden: show. Exited: recreate.

Neovim can't close a tab page's last window, so such views stay open.

## Layout

Panels are editor-level splits (`nvim_open_win` with `win = -1`).
`style_panel` sets their options (winfix size, no number/signcolumn, winbar)
whenever they get a buffer: `'winbar'` is global-local, so a buffer new to the
window would otherwise get the empty global value.

The right panel is full height. Opening the bottom panel spans it, so
`wincmd L` moves the right window back, keeping its view and width.

Floats are centered, sized as a fraction or absolute, and titled with the name.

## Winbar

`winbar()` renders the slot's terminals as ` N name `, highlighting the one in
that window, and is refreshed with `redrawstatus!` on create, kill, rename and
cycle.

## Non-features

- Exactly two slots: several terminals per slot cover the rest without extra
  window management.
- No status indicators: that needs shell hooks (OSC 133).
- No default keymaps and no `send` reference formats: those belong in the
  user config.

Possible later: clickable winbar, bracketed paste for multi-line `send`,
session persistence.
