--------------------------------------------------------------------------------
-- General options
--------------------------------------------------------------------------------
vim.g.mapleader = " "
vim.opt.mouse = 'a'
vim.o.exrc = true -- Load per-project config (this should now be secure??)

vim.opt.termguicolors = true -- Enable true colors
vim.opt.number = true -- Enable line numbers
vim.opt.cursorline = true -- Highlight the current line
vim.opt.scrolloff = 8 -- Scroll before reaching the end of the buffer

vim.opt.ignorecase = true -- Ignore case in search
vim.opt.smartcase = true -- Search case sensitive when using an uppercase
vim.opt.confirm = true -- Instead of failing if a buffer is unsaved, ask

-- TAB settings
vim.opt.expandtab = true
vim.opt.tabstop = 2
vim.opt.shiftwidth = 0 -- same as tabstop
vim.opt.softtabstop = 0 -- same as tabstop
vim.opt.smarttab = true -- not strictly needed

-- Open splits in the right
vim.opt.splitright = true

-- Always show the sign column (prevents text shifting when signs appear/disappear)
vim.opt.signcolumn = "yes"

--------------------------------------------------------------------------------
-- General helper functions
--------------------------------------------------------------------------------
local function map(mode, shortcut, command)
  vim.api.nvim_set_keymap(mode, shortcut, command, { noremap = true, silent = true })
end

local function nmap(shortcut, command)
  map('n', shortcut, command)
end

local function imap(shortcut, command)
  map('i', shortcut, command)
end

local function vmap(shortcut, command)
  map('v', shortcut, command)
end

function TogglePaste()
  vim.o.paste = not vim.o.paste
  print("Paste mode: " .. (vim.o.paste and "ON" or "OFF"))
end

-- Returns "file:line" (normal mode) or "file:start-end" (visual range).
-- When called from a visual mapping, pass visual=true so the '< and '> marks
-- of the current selection are used; otherwise the cursor line is used.
local function GetFilePathWithLine(visual)
  local filepath = vim.fn.expand('%:~:.')
  if filepath == '' then
    return nil
  end

  if visual then
    local start_line = vim.fn.line("'<")
    local end_line = vim.fn.line("'>")
    if start_line ~= 0 and start_line ~= end_line then
      return filepath .. ':' .. start_line .. '-' .. end_line
    end
    if start_line ~= 0 then
      return filepath .. ':' .. start_line
    end
  end

  return filepath .. ':' .. vim.fn.line('.')
end

-- Copy "file:line(s)" to the unnamed and system clipboard
function CopyFilePathWithLine(visual)
  local path_with_line = GetFilePathWithLine(visual)
  if not path_with_line then
    vim.notify('No file in current buffer', vim.log.levels.WARN)
    return
  end

  vim.fn.setreg('"', path_with_line)  -- vim clipboard
  vim.fn.setreg('+', path_with_line)   -- system clipboard
  print('Copied: ' .. path_with_line)
end

local function ToggleDiffView()
  for tab_idx, tab in ipairs(vim.api.nvim_list_tabpages()) do
    local ok, wins = pcall(vim.api.nvim_tabpage_list_wins, tab)
    if ok then
      for _, win in ipairs(wins) do
        local buf = vim.api.nvim_win_get_buf(win)
        local ft = vim.api.nvim_get_option_value("filetype", { buf = buf })
        if ft == "DiffviewFiles" then
          -- If we're not on the Diffview tab, go to it
          if tab ~= vim.api.nvim_get_current_tabpage() then
            vim.api.nvim_set_current_tabpage(tab)
          else
            -- If we're already on it, close Diffview
            vim.cmd("DiffviewClose")
          end
          return
        end
      end
    end
  end
  -- If no Diffview tab is open, open it
  vim.cmd("DiffviewOpen")
end

-- Smart gf for toggleterm: opens files in the previous window
local function SmartGotoFile()
  local is_toggleterm = vim.bo.filetype == "toggleterm"

  if not is_toggleterm then
    vim.cmd("normal! gf") -- forward to gf
    return
  end

  -- Get the word under cursor (cWORD includes special chars)
  local cword = vim.fn.expand("<cWORD>")

  -- Parse file path, line number, and column
  -- Matches: filepath[:line[:column]]
  local filepath, line, col = cword:match("^([^:]+):?(%d*)%:?(%d*)")

  if not filepath or filepath == "" then
    vim.notify("No valid file path under cursor", vim.log.levels.WARN)
    return
  end

  -- Convert to numbers (or nil if not present)
  line = line and line ~= "" and tonumber(line) or nil
  col = col and col ~= "" and tonumber(col) or nil

  -- Check if file exists
  if vim.fn.filereadable(filepath) ~= 1 then
    vim.notify("File not found: " .. filepath, vim.log.levels.ERROR)
    return
  end

  -- Go to previous window
  vim.cmd("wincmd p")

  -- Open the file
  vim.cmd("edit " .. vim.fn.fnameescape(filepath))

  -- Jump to line and column if specified
  if line then
    vim.api.nvim_win_set_cursor(0, {line, col and (col - 1) or 0})
    -- Center the cursor line
    vim.cmd("normal! zz")
  end
end

--------------------------------------------------------------------------------
-- General commands
--------------------------------------------------------------------------------

-- Change the pwd to the directory containing the current file
vim.api.nvim_create_user_command('Cwd', 'cd %:h', {})

-- Toggle copilot
vim.api.nvim_create_user_command('CP', 'Copilot toggle', {})

-- Compare current file with closest upstream version
vim.api.nvim_create_user_command('CompareUpstream', function()
  local current_file = vim.fn.expand('%:.')

  if current_file == '' then
    vim.notify('No file in current buffer', vim.log.levels.ERROR)
    return
  end

  -- Call the bash utility to get upstream hash
  local upstream_hash = vim.fn.system('find-closest-upstream-hash'):gsub('%s+', '')

  if vim.v.shell_error ~= 0 then
    vim.notify('Could not find upstream merge commit', vim.log.levels.ERROR)
    return
  end

  vim.notify(string.format('Comparing with upstream: %s', upstream_hash:sub(1, 8)))
  vim.cmd(string.format('DiffviewOpen %s -- %s', upstream_hash, current_file))
end, {})

-- Helper function to run llvm-to-dot with optional flags
local function run_llvm_to_dot(start_line, end_line, extra_args)
  extra_args = extra_args or {}

  -- Get the selected lines
  local lines = vim.api.nvim_buf_get_lines(0, start_line - 1, end_line, false)

  -- Join lines with newline and send to llvm-to-dot via stdin
  local input = table.concat(lines, "\n")

  -- Build command arguments: llvm-to-dot [extra_args] - output.pdf
  local cmd = { "llvm-to-dot" }
  for _, arg in ipairs(extra_args) do
    table.insert(cmd, arg)
  end
  table.insert(cmd, "-")
  table.insert(cmd, vim.fn.expand("~/clipboard/nvim-dot.pdf"))

  vim.system(
    cmd,
    { stdin = input },
    function(result)
      if result.code ~= 0 then
        vim.schedule(function()
          vim.notify("llvm-to-dot failed:\n" .. (result.stderr or "Unknown error"), vim.log.levels.ERROR)
        end)
      else
        vim.schedule(function()
          vim.notify("llvm-to-dot completed successfully", vim.log.levels.INFO)
        end)
      end
    end
  )
end

-- Dot command that sends the visual selection to llvm-to-dot
vim.api.nvim_create_user_command("Dot", function(opts)
  -- If no range provided, use entire buffer
  local start_line = opts.line1
  local end_line = opts.line2
  if opts.range == 0 then
    start_line = 1
    end_line = vim.api.nvim_buf_line_count(0)
  end
  run_llvm_to_dot(start_line, end_line)
end, { range = true, desc = "Send visual selection (or entire buffer) to llvm-to-dot" })

-- DotNameOnly command with --name-only flag
vim.api.nvim_create_user_command("DotNameOnly", function(opts)
  -- If no range provided, use entire buffer
  local start_line = opts.line1
  local end_line = opts.line2
  if opts.range == 0 then
    start_line = 1
    end_line = vim.api.nvim_buf_line_count(0)
  end
  run_llvm_to_dot(start_line, end_line, { "--name-only" })
end, { range = true, desc = "Send visual selection (or entire buffer) to llvm-to-dot with --name-only" })

-- Visual mode mappings
vmap('<Leader>.', ':Dot<CR>')
vmap('<Leader>,', ':DotNameOnly<CR>')

nmap('<Leader>.', ':Dot<CR>')
nmap('<Leader>,', ':DotNameOnly<CR>')

--------------------------------------------------------------------------------
-- General mappings
--------------------------------------------------------------------------------

-- Split movement
nmap("<c-j>", "<c-w>j")
nmap("<c-k>", "<c-w>k")
nmap("<c-l>", "<c-w>l")
nmap("<c-h>", "<c-w>h")

-- Tabs
nmap("H", ":tabp<CR>")
nmap("L", ":tabn<CR>")
nmap("<Leader>t", ":tabnew<CR>")
nmap("<Leader>T", ":tabclose<CR>")

-- Windows
nmap("<Leader>q", ":close<CR>")
nmap("<Leader>Q", ":tabonly | only<CR>")

-- Splits
nmap("<Leader>v", ":vsplit<CR>")
nmap("<Leader>x", ":split<CR>")

-- Big steps
nmap("J", "<c-d>")
nmap("K", "<c-u>")

-- Previous and next in change list
nmap("<c-y>", "g,")  -- next change
nmap("<c-u>", "g;")  -- prev change

-- Indent blocks of code using left/right arrows
vmap("<Left>", "<gv")   -- shift left and reselect
vmap("<Right>", ">gv")  -- shift right and reselect

-- Move blocks of code using up/down arrows
vmap("<Up>", ":m '<-2<CR>gv=gv")     -- move lines up
vmap("<Down>", ":m '>+1<CR>gv=gv")   -- move lines down

-- :tnoremap -> exit the terminal with esc
vim.keymap.set('t', '<Esc>', [[<C-\><C-n>]])

-- Send a literal <Esc> to the running terminal program (e.g. cursor-agent)
vim.keymap.set('t', '<C-e>', function()
  local chan = vim.b[vim.api.nvim_get_current_buf()].terminal_job_id
  if chan then vim.fn.chansend(chan, '\27') end
end, { desc = 'Send literal Escape to terminal program' })

-- Smart gf mapping
vim.keymap.set('n', 'gf', function() SmartGotoFile() end, { noremap = true, silent = true, desc = "Smart goto file" })

-- WSL clipboard management
if vim.fn.has('wsl') == 1 and vim.fn.executable('win32yank.exe') == 1 then
  vim.g.clipboard = {
    name = "win32yank",
    copy = {
      ["+"] = "win32yank.exe -i --crlf",
      ["*"] = "win32yank.exe -i --crlf",
    },
    paste = {
      ["+"] = "win32yank.exe -o --lf",
      ["*"] = "win32yank.exe -o --lf",
    },
    cache_enabled = 0,
  }
end
-- END
-- Copy to system clipboard
vmap("<leader>C", "\"*y")

-- Copy current file path with line number
nmap("<leader>p", ":lua CopyFilePathWithLine()<CR>")
vmap("<leader>p", ":<C-u>lua CopyFilePathWithLine(true)<CR>")

-- Toggle between paste mode
nmap("<leader>P", ":lua TogglePaste()<CR>")

-- cursor-agent: persistent vertical terminal using the built-in terminal
-- Supports default args via cursor_agent_args (initially empty).
ToggleCursorAgent = (function()
  local buf = nil
  local win = nil
  local cursor_agent_args = ""

  local function buf_valid()
    return buf ~= nil and vim.api.nvim_buf_is_valid(buf)
  end

  local function win_valid()
    return win ~= nil and vim.api.nvim_win_is_valid(win)
  end

  -- Note: global object
  SendToCursorAgent = function(text)
    if not buf_valid() then
      vim.notify("cursor-agent terminal is not open", vim.log.levels.WARN)
      return
    end
    local chan = vim.b[buf].terminal_job_id
    if chan then
      vim.fn.chansend(chan, text)
    end
    FocusCursorAgent()
  end

  -- Note: global object
  FocusCursorAgent = function()
    if win_valid() then
      vim.api.nvim_set_current_win(win)
      vim.cmd("startinsert")
    else
      ToggleCursorAgent()
    end
  end

  return function(args)
    if args and args ~= "" then
      cursor_agent_args = args
    end

    if win_valid() then
      -- Terminal is visible: hide it
      vim.api.nvim_win_hide(win)
      win = nil
    elseif buf_valid() then
      -- Terminal exists but is hidden: open a vertical split and show it
      vim.cmd("vsplit")
      win = vim.api.nvim_get_current_win()
      vim.api.nvim_win_set_buf(win, buf)
      vim.cmd("startinsert")
    else
      -- No terminal yet: create a new buffer, open it in a vertical split,
      -- then start the terminal in that buffer (avoids converting the shared
      -- buffer that both splits initially point at)
      buf = vim.api.nvim_create_buf(false, true)
      vim.cmd("vsplit")
      win = vim.api.nvim_get_current_win()
      vim.api.nvim_win_set_buf(win, buf)
      local cmd = "cursor-agent"
      if cursor_agent_args ~= "" then
        cmd = cmd .. " " .. cursor_agent_args
      end
      vim.fn.termopen(cmd, {
        on_exit = function()
          vim.schedule(function()
            --if win_valid() then
            --  vim.api.nvim_win_close(win, true)
            --end
            --if buf_valid() then
            --  vim.api.nvim_buf_delete(buf, { force = true })
            --end
            buf = nil
            win = nil
          end)
        end,
      })
      vim.cmd("startinsert")
    end
  end
end)()

vim.api.nvim_create_user_command("CursorAgent", function(opts)
  ToggleCursorAgent(opts.args ~= "" and opts.args or nil)
end, { nargs = "?", desc = "Toggle cursor-agent vertical terminal (optional: extra args)" })

function SendSelectionToCursorAgent()
  local path = vim.fn.expand('%:.')
  local start_line = vim.fn.line("'<")
  local end_line = vim.fn.line("'>")
  local ref = '@' .. path .. ':' .. start_line .. '-' .. end_line
  SendToCursorAgent(ref)
end

nmap("<Leader>cU", ":lua ToggleCursorAgent()<CR>")
vmap("<Leader>cu", ":lua SendSelectionToCursorAgent()<CR>")
nmap("<Leader>cu", ":lua FocusCursorAgent()<CR>")

--------------------------------------------------------------------------------
-- Plugins and plugin mappings
--------------------------------------------------------------------------------

-- Bootstrap lazy.nvim
-- On Linux in ~/.local/share/nvim/lazy
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then -- if we can't find lazy
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
      { "\nPress any key to exit..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  spec = {

    -- "Better" highlighting (not lazy loaded)
    -- Tree-sitter is now builtin (0.12)
    -- https://samuellawrentz.com/blog/nvim-treesitter-archived-neovim-0-12-migration/
    -- I do need tree-sitter-cli? Auto TSInstall does not seem to work any
    -- more, but :TSInstall <xyz> works?
    {
      "nvim-treesitter/nvim-treesitter",
      build = ":TSUpdate", -- ensures parsers are updated on install/update
      -- config = function()
      -- 	require('nvim-treesitter').install {
      --       'lua', 'c', 'cpp', 'vim', 'vimdoc',
      --       'markdown', 'markdown_inline', 'llvm',
      --       'tablegen', 'bash', 'python', 'query', 'yaml',
      --   }
      -- end,
    },

    -- Context info (e.g., function name) (lazy load on key)
    {
      'nvim-treesitter/nvim-treesitter-context',
      dependencies = { "nvim-treesitter/nvim-treesitter" },
      keys = {
        { "<Leader>C", "<cmd>TSContext toggle<CR>" },
      },
      config = function()
        require'treesitter-context'.setup{
          enable = false, -- disable by default
        }
      end,
    },

    -- File sidebar (lazy load on command)
    {
      "nvim-tree/nvim-tree.lua",
      cmd = { "NvimTreeToggle", "NvimTreeFocus" }, -- loads when these commands are used
      keys = {
        { "<Leader>N", "<cmd>NvimTreeToggle<CR>" },
      },
      dependencies = { "nvim-tree/nvim-web-devicons" }, -- optional, for file icons
      config = function()
        require("nvim-tree").setup({
          -- your nvim-tree config here
        })
      end,
    },

    -- Easymotion-like navigation (lazy load on key)
    {
      "smoka7/hop.nvim",
      version = "*",
      keys = {
        { "<leader>h", "<cmd>HopWordCurrentLineBC<CR>" },
        { "<leader>l", "<cmd>HopWordCurrentLineAC<CR>" },
        { "<leader>j", "<cmd>HopLineAC<CR>" },
        { "<leader>k", "<cmd>HopLineBC<CR>" },
      },
      config = function()
        require("hop").setup { keys = "asdfghjkl;qwertyuiopzxcvbnm" }
      end,
    },

    -- Fugitive (git) (lazy load on commands)
    -- Note: to open a version of the commit in git blame, use ~
    --       then you can see the new blame (follow e.g., reformat)
    {
      'tpope/vim-fugitive',
      cmd = {
        "Git", "G", "Gdiffsplit", "Gread", "Gwrite", "Ggrep", "GMove",
        "GDelete", "GBrowse", "Gedit",
      },
      keys = {
        { "giG", "<cmd>:Git<CR>" },
        { "giC", "<cmd>:Git commit -v<CR>" },
        --{ "gS", "<cmd>:Git status<CR>" }, -- repaced with floating terminal
        { "giL", "<cmd>:Git log -n 200 master..<CR>" }, -- opening the entire log is not a good fit, use the terminal (see the toggle term 'gl' map)
      },
    },

    -- Git signs and buffer navigation (git changes next to lines etc.).
    -- Always load it, as it decorates the buffer.
    {
      'lewis6991/gitsigns.nvim',
      config = function()
        nmap("gn", "<cmd>Gitsigns nav_hunk next<CR>")
        nmap("gp", "<cmd>Gitsigns nav_hunk prev<CR>")

        nmap("gP", "<cmd>Gitsigns preview_hunk<CR>")
        vmap("gP", ":'<,'>Gitsigns preview_hunk<CR>") -- visual

        nmap("giS", "<cmd>Gitsigns stage_hunk<CR>")
        vmap("giS", ":'<,'>Gitsigns stage_hunk<CR>") -- visual

        nmap("gib", "<cmd>Gitsigns blame_line<CR>")
        nmap("giB", "<cmd>Gitsigns blame<CR>")
      end,
    },

    -- Diff view (git) (lazy load on commands)
    {
      'sindrets/diffview.nvim',
      cmd = {
        "DiffviewOpen", "DiffviewClose", "DiffviewToggleFiles",
        "DiffviewFocusFiles", "DiffviewFileHistory",
      },
      keys = {
        { "<Leader>D", ToggleDiffView },
      },
      config = function()
        -- config
        require("diffview").setup({
          keymaps = {
            file_panel = {
              ["L"] = false, -- Unmap
              { "n", "<tab>", require("diffview.config").actions.open_commit_log, { desc = "Open the commit log panel" } },
            },
          },
        })
      end,
    },

    -- Terminal (lazy load on command)
    {
      'akinsho/toggleterm.nvim',
      version = "*",
      cmd = { "ToggleTerm", "TermExec" },
      keys = {
        { "tt", "<cmd>ToggleTerm<CR>" },
        --{ "ff", function() FocusToggleTerm() end }, -- TODO: rethink mappings
        { "<Leader>r", "<cmd>TermExec cmd='!!'<CR>" }, -- re-run the last command in the terminal
        { "gil", function() FloatingGitLog() end },
        { "gis", function() FloatingGitStatus() end },
        { "gig", function() FloatingLazyGit() end },
        { "<Leader>fO", function() FloatingLF() end }, -- lf in the nvim cwd
        { "<Leader>fB", function() FloatingLF(vim.fn.expand("%:p:h")) end }, -- lf in the current file's directory
      },
      config = function()
        require("toggleterm").setup({
          -- config here
        })

        -- Create a floating git log window
        function FloatingGitLog()
          local Terminal = require("toggleterm.terminal").Terminal
          local git_log_term = Terminal:new({
            cmd = "git log",
            direction = "float",
            close_on_exit = true,
          })
          git_log_term:toggle()
        end

        -- Create a floating git status
        function FloatingGitStatus()
          local Terminal = require("toggleterm.terminal").Terminal
          local git_log_term = Terminal:new({
            cmd = "git -c color.ui=always status | less -R",
            direction = "float",
            close_on_exit = true,
          })
          git_log_term:toggle()
        end

        -- Create a floating lazygit window
        function FloatingLazyGit()
          local Terminal = require("toggleterm.terminal").Terminal
          local git_log_term = Terminal:new({
            cmd = "lazygit",
            direction = "float",
            close_on_exit = true,
          })
          git_log_term:toggle()
        end

        -- Create a floating lf file picker starting in `dir` if provided (and correct) and cwd otherwise
        function FloatingLF(dir)
          if dir and vim.fn.isdirectory(dir) == 0 then dir = nil end
          local Terminal = require("toggleterm.terminal").Terminal
          local origin_win = vim.api.nvim_get_current_win()
          local selection = vim.fn.tempname()
          local lf_term = Terminal:new({
            cmd = "lf -command 'map <enter> open' -selection-path " .. vim.fn.shellescape(selection),
            dir = dir,
            direction = "float",
            close_on_exit = true,
            on_exit = function()
              -- Scheduled so it runs after toggleterm has closed the float
              vim.schedule(function()
                if vim.fn.filereadable(selection) == 0 then return end
                local files = vim.fn.readfile(selection)
                vim.fn.delete(selection) -- delete tmp file
                if vim.api.nvim_win_is_valid(origin_win) then
                  vim.api.nvim_set_current_win(origin_win)
                end
                for _, file in ipairs(files) do
                  vim.cmd.edit(vim.fn.fnameescape(file))
                end
              end)
            end,
          })
          lf_term:toggle()
        end

        -- Toggle focus on ToggleTerm (with closure for state)
        -- Moves back to the previous window (buffer), even when it's on
        -- another tab. Also supports manual movement into the terminal.
        -- Note: assumes one terminal with id=1 (I don't use multiple
        -- interactive terminals as of now)
        FocusToggleTerm = (function()
          local last_tab, last_win
          local using_keybind = false  -- Flag to track if we used the keybind

          -- Track when entering terminal manually (not via keybind)
          vim.api.nvim_create_autocmd("WinEnter", {
            callback = function()
              if vim.bo.filetype == "toggleterm" and not using_keybind then
                -- Manual navigation: previous window is in current tab
                local prev_winnr = vim.fn.winnr('#')
                if prev_winnr ~= 0 then
                  last_tab = vim.api.nvim_get_current_tabpage()
                  last_win = vim.fn.win_getid(prev_winnr)
                end
              end
              -- Reset the flag after window enter
              using_keybind = false
            end,
          })

          return function()
            if vim.bo.filetype == "toggleterm" then
              -- Returning from terminal
              if last_tab and last_win then
                vim.api.nvim_set_current_tabpage(last_tab)
                vim.api.nvim_set_current_win(last_win)
              else
                vim.cmd("wincmd p")
              end
            else
              -- Going to terminal via keybind
              using_keybind = true
              last_tab = vim.api.nvim_get_current_tabpage()
              last_win = vim.api.nvim_get_current_win()

              local Terminal = require("toggleterm.terminal").Terminal
              local focus_term = Terminal:new({id=1}) -- first terminal

              if focus_term:is_open() then
                focus_term:focus()
              else
                focus_term:toggle()
              end
              vim.schedule(function()
                vim.cmd("startinsert")
              end)
            end
          end
        end)()

      end
    },

    -- Get GitLab url for line (lazy load on key)
    {
      "juacker/git-link.nvim",
      keys = {
        {
          "<Leader>L",
          function() require("git-link.main").copy_line_url() end,
          desc = "Copy git link",
          mode = { "n", "x" },
        },
      },
    },

    -- Custom Zoom command (zoom a buffer) using nvim-mini (lazy load on command)
    {
      'nvim-mini/mini.misc',
      version = false,

      cmd = "Zoom", -- load on custom command
      keys = {
        { "<Leader>z", "<cmd>Zoom<CR>" },
      },
      config = function()
        -- Create the custom command
        vim.api.nvim_create_user_command(
          'Zoom',
          function()
            require('mini.misc').zoom(0,
            -- same options as nvim_open_win
            {
              border = "rounded",
              title = "Zoom: " .. vim.fn.expand('%'),
            })
          end,
          { desc = 'Toggle zoom of the current buffer' }
        )
      end,
    },

    -- Window movement (why is this not part of neovim...) (lazy load on key)
    {
      "MisanthropicBit/winmove.nvim",
      keys = {
        { "wr", function() require("winmove").start_mode("resize") end },
        { "wm", function() require("winmove").start_mode("move") end },
        { "ws", function() require("winmove").start_mode("swap") end },
      },
    },

    -- Highlight multiple words (lazy load on key)
    -- Note: this is a vim plugin
    {
      'lfv89/vim-interestingwords',
      init = function()
        vim.g.interestingWordsDefaultMappings = 0 -- don't load the default bindings
      end,
      keys = {
        { "<leader>m", ":call InterestingWords('n')<CR>", mode = "n", desc = "Mark word (normal)" },
        { "<leader>m", ":call InterestingWords('v')<CR>", mode = "v", desc = "Mark word (visual)" },
        { "<leader>M", ":call UncolorAllWords()<CR>", mode = "n", desc = "Uncolor all words" },
      },
    },

    -- Telescope (Fuzzy search of many things) (lazy load on key)
    {
      'nvim-telescope/telescope.nvim',
      dependencies = {
        "nvim-lua/plenary.nvim",
        'sharkdp/fd', -- better find (TODO: check if this works)

        -- Extensions
        "nvim-telescope/telescope-live-grep-args.nvim",
        "nvim-telescope/telescope-file-browser.nvim",
        {
          'nvim-telescope/telescope-fzf-native.nvim',
          build = 'make',
        },
        "nvim-telescope/telescope-ui-select.nvim",

      },

      cmd = "Open", -- load on custom Open command
      keys = {
        -- Search files
        { "<c-p>", function() require("telescope.builtin").find_files() end },
        { "<Leader><c-p>", function() require("telescope.builtin").find_files({cwd = require('telescope.utils').buffer_dir() }) end },

        -- Navigate buffers
        { "<Leader>be", function() require("telescope.builtin").buffers({ sort_mru = true, ignore_current_buffer = false }) end },

        -- Quickfix search
        { "<c-q>", function() require("telescope.builtin").quickfix() end },

        -- [git] Changed files
        { "<Leader>gis", function() require("telescope.builtin").git_status() end },

        -- [git] Change branch
        { "<Leader>gib", function() require("telescope.builtin").git_branches() end },

        -- Resume last telescope window
        { "<Leader>o", function() require("telescope.builtin").resume() end },

        -- [LSP] Symbols in the current buffer
        { "<Leader>s", function() require("telescope.builtin").lsp_document_symbols() end },

        -- [LSP] References to the current symbol
        { "gr", function() require("telescope.builtin").lsp_references() end },

        -- Keymap search
        { "g?", function() require("telescope.builtin").keymaps() end },

        -- Navigate files
        { "<Leader>fo", function() require("telescope").extensions.file_browser.file_browser({initial_mode = 'normal'}) end },
        { "<Leader>fb", function() require("telescope").extensions.file_browser.file_browser({initial_mode = 'normal', path='%:p:h', select_buffer=true}) end },

        -- Live grep search
        { "<c-f>", function() require("telescope").extensions.live_grep_args.live_grep_args() end },
        -- Live grep search starting from the visual selection
        { "<c-f>", function()
          -- Save and restore unnamed register to avoid clobbering yy
          local saved = vim.fn.getreg('"')
          local saved_type = vim.fn.getregtype('"')
          vim.cmd('noau normal! "vy')
          local selection = vim.fn.getreg('v')
          vim.fn.setreg('"', saved, saved_type)
          require("telescope").extensions.live_grep_args.live_grep_args({ default_text = selection })
        end, mode = "v" },

        --
        -- These should be project specific (maybe through a callback??)
        --
        { "<Leader><Leader>l", function() require("telescope.builtin").find_files({ search_dirs={'llvm/lib','llvm/include'} }) end },
        { "<Leader><Leader>c", function() require("telescope.builtin").find_files({ search_dirs={'clang/lib','clang/include'} }) end },
        { "<Leader><Leader>p", function() require("telescope.builtin").find_files({ search_dirs={'llvm/lib', 'llvm/include', 'clang/lib','clang/include'} }) end },

        -- project specific searches
        { "<Leader><Leader>fl", function() require("telescope").extensions.live_grep_args.live_grep_args({ search_dirs = {'llvm/lib', 'llvm/include'} }) end },   -- llvm
        { "<Leader><Leader>fc", function() require("telescope").extensions.live_grep_args.live_grep_args({ search_dirs = {'clang/lib', 'clang/include'} }) end }, -- clang
        { "<Leader><Leader>fp", function() require("telescope").extensions.live_grep_args.live_grep_args({ search_dirs = {'llvm/lib', 'llvm/include', 'clang/lib', 'clang/include'} }) end }, -- main project files
      },

      config = function()
        local telescope = require('telescope')

        -- setup telescope
        telescope.setup({

          -- Extension config
          extensions = {
            live_grep_args = {
              mappings = {
                i = {
                  ["<C-i>"] = require("telescope-live-grep-args.actions").quote_prompt({ postfix = " --iglob " }),
                },
              },
            },
          },
        })

        -- load the extension
        telescope.load_extension('live_grep_args')
        telescope.load_extension('file_browser')
        telescope.load_extension('fzf')
        telescope.load_extension('ui-select')

        --
        -- Custom commands based on telescope
        --

        -- Create the :Open command that launches the file browser at some location
        vim.api.nvim_create_user_command(
          'Open',
          function(opts)
            require('telescope').extensions.file_browser.file_browser({
              initial_mode = 'normal',
              hide_parent_dir = true,
              path = opts.args ~= "" and opts.args or vim.fn.expand("%:p:h"),
            })
          end,
          { nargs = "?", complete = 'file'}
        )
      end
    },

    -- Render Markdown
    {
      "MeanderingProgrammer/render-markdown.nvim",
      dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-tree/nvim-web-devicons' },
      cmd = {
        "RenderMarkdown",
      },
      config = function()
        require("render-markdown").setup({
          code = {
            language_border = ' ',
          },
          file_types = { "markdown", "vimwiki", "codecompanion" },
        })
      end,
    },

    -- AI integration --
    -- Copilot (lazy load on command)
    {
      "zbirenbaum/copilot.lua",
      --tag = "v2.0.0",
      cmd = {
        "Copilot",
      },
      keys = {
        { "<Leader>cp", "<cmd>Copilot toggle<CR>"},
      },
      opts = {
        suggestion = {
          enabled = true,
          auto_trigger = true,
          keymap = {
            accept = "<C-p>", -- accept suggestion
            next = "<C-l>",
            prev = "<C-h>",
            dismiss = "<C-c>", -- no real need to dismiss
          },
        },
        panel = {
          enabled = false -- have a browsable suggestion list
        },
        filetypes = {
          ["*"] = true,
          ["markdown"] = true,
          ["gitcommit"] = true,
        },
      },
      config = function(_, opts)
        require("copilot").setup(opts)
      end,
    },

    -- CodeCompanion AI chat/agent (lazy load on command)
    {
      "olimorris/codecompanion.nvim",
      dependencies = {
        "nvim-lua/plenary.nvim",
        "nvim-treesitter/nvim-treesitter",
        "j-hui/fidget.nvim",
        "MeanderingProgrammer/render-markdown.nvim",
      },
      cmd = {
        "CodeCompanion",
        "CodeCompanionChat",
        "CodeCompanionActions",
        "CodeCompanionCmd",
      },
      keys = {
        { "<Leader>cc", "<cmd>CodeCompanionChat Toggle<CR>", mode = { "n" }, desc = "Toggle CodeCompanion Chat" },
        { "<Leader>cc", "<cmd>CodeCompanionChat<CR>", mode = { "v" }, desc = "Add selection to CodeCompanion Chat" },
        { "<Leader>ca", "<cmd>CodeCompanionActions<CR>", mode = { "n", "v" }, desc = "CodeCompanion Actions" },
        { "<Leader>ci", "<cmd>CodeCompanion<CR>", mode = "v", desc = "Inline CodeCompanion" },
      },
      config = function()
        require("codecompanion").setup({
          -- cursor support, comment out adapter to disable
          -- adapters = {
          --   cursor_cli = function()
          --     return require("codecompanion.adapters").extend("cursor_cli", {})
          --   end,
          -- },
          prompt_library = {
            markdown = {
              dirs = {
                "/u/kortbeek/prompts", -- Or absolute paths
              },
            },
          },
          ------------
          -- Cursor --
          ------------
          -- strategies = {
          --   chat = {
          --     adapter = {
          --       name = "cursor_cli",
          --       model = "claude-sonnet-4-6",
          --     },
          --   },
          --   inline = {
          --     adapter = false, -- Disabled: cursor-cli doesn't support inline
          --   },
          --   cmd = {
          --     adapter = false, -- Disabled: cursor-cli doesn't support cmd (I think)
          --   },
          -- },
          -------------
          -- Copilot --
          -------------
          strategies = {
            chat = {
              adapter = {
                name = "copilot",
                model = "claude-sonnet-4.6",
              },
            },
            inline = {
              adapter = {
                name = "copilot",
                model = "claude-sonnet-4.6",
              },
            },
            cmd = {
              adapter = {
                name = "copilot",
                model = "claude-sonnet-4.6",
              },
            },
          },
          display = {
            chat = {
              window = {
                layout = "vertical",
                width = 0.4,
              },
              stream = true,
            },
            action_palette = {
              provider = "telescope",
            },
          },
          opts = {
            log_level = "INFO",
          },
        })
      end,
    },

    -- Autocomplete (always load)
    {
      "hrsh7th/nvim-cmp",
      dependencies = {
        "hrsh7th/cmp-nvim-lsp",
        "hrsh7th/cmp-buffer",
        "hrsh7th/cmp-path",
        "hrsh7th/cmp-cmdline",
        --"zbirenbaum/copilot-cmp", -- copilot (disabled for now)
        -- "hrsh7th/cmp-vsnip", -- NO SNIPPETS FOR NOW (snippets are also quite slow, so I should lazy load them if I want them)
        -- "hrsh7th/vim-vsnip", -- NO SNIPPETS FOR NOW

      },
      config = function()
        local cmp = require("cmp")
        cmp.setup({
          snippet = {
            -- REQUIRED - you must specify a snippet engine
            expand = function(args)
              --vim.fn["vsnip#anonymous"](args.body) -- vsnip -- NO SNIPPETS FOR NOW
            end,
          },

          -- Mappings
          mapping = {
            ['<c-b>'] = cmp.mapping(cmp.mapping.scroll_docs(-4), { 'i', 'c' }),
            ['<c-f>'] = cmp.mapping(cmp.mapping.scroll_docs(4), { 'i', 'c' }),
            ['<c-j>'] = cmp.mapping(cmp.mapping.select_next_item(), { 'i', 'c' }),
            ['<c-k>'] = cmp.mapping(cmp.mapping.select_prev_item(), { 'i', 'c' }),
            ['<c-Space>'] = cmp.mapping(cmp.mapping.complete(), { 'i', 'c' }),
            ['<c-y>'] = cmp.config.disable, -- Specify `cmp.config.disable` if you want to remove the default `<C-y>` mapping.
            ['<c-e>'] = cmp.mapping({
                i = cmp.mapping.abort(),
                c = cmp.mapping.close(),
            }),
            ['<CR>'] = cmp.mapping.confirm({ select = true }), -- Set `select` to `false` to only confirm explicitly selected items.
          },

          -- Sources in order of priority
          sources = {
            { name = "nvim_lsp" },
            { name = " codecompanion" },
            -- { name = "vsnip" }, -- NO SNIPPETS FOR NOW
            --{ name = "copilot" }, -- copilot in the autocomplete is not great
            { name = "buffer", keyword_length = 5 }, -- suggest after # chars
            { name = "path", keyword_length = 10 },
          },

          -- other cmp config...
        })

        -- Optional: cmdline completion
        cmp.setup.cmdline(":", {
          sources = {
            { name = "cmdline", keyword_length = 4 },
            --{ name = "path" },
          }
        })

      end,
    },

    {
      "neovim/nvim-lspconfig",
      config = function()
        local util = require("lspconfig.util")

        --
        -- General LSP Mappings
        --

        -- LSP keybindings specific for each completer
        nmap('<space>e', '<cmd>lua vim.diagnostic.open_float()<CR>')
        nmap('[d', '<cmd>lua vim.diagnostic.goto_prev()<CR>')
        nmap(']d', '<cmd>lua vim.diagnostic.goto_next()<CR>')
        nmap('<space>E', '<cmd>lua vim.diagnostic.setloclist()<CR>')

        --
        -- LSP Language Setup
        --

        local capabilities = vim.lsp.protocol.make_client_capabilities()
        local on_attach_clangd = function(client, bufnr)
          -- Clangd Mappings
          local opts = { noremap=true, silent=true }
          vim.api.nvim_buf_set_keymap(bufnr, 'n', 'gD', '<cmd>lua vim.lsp.buf.declaration()<CR>', opts)
          vim.api.nvim_buf_set_keymap(bufnr, 'n', 'gd', '<cmd>lua vim.lsp.buf.definition()<CR>', opts)
          vim.api.nvim_buf_set_keymap(bufnr, 'n', 'gi', '<cmd>lua vim.lsp.buf.implementation()<CR>', opts)
          vim.api.nvim_buf_set_keymap(bufnr, 'n', 'gt', '<cmd>lua vim.lsp.buf.type_definition()<CR>', opts)
          vim.api.nvim_buf_set_keymap(bufnr, 'n', 'gR', '<cmd>lua vim.lsp.buf.references()<CR>', opts) -- 'gr' is telescope version
          -- non-"go"-actions
          vim.api.nvim_buf_set_keymap(bufnr, 'n', '<Leader>i', '<cmd>lua vim.lsp.buf.hover()<CR>', opts)
          vim.api.nvim_buf_set_keymap(bufnr, 'n', '<Leader>A', '<cmd>lua vim.lsp.buf.code_action()<CR>', opts)
          vim.api.nvim_buf_set_keymap(bufnr, 'n', '<Leader>R', '<cmd>lua vim.lsp.buf.rename()<CR>', opts)
        end

        -- Function to check for compile_commands.json in current or build directory
        local function find_compile_commands_dir()
          local cwd = vim.fn.getcwd()
          local dirs = {
            cwd,
            cwd .. "/build",
          }
          for _, dir in ipairs(dirs) do
            if vim.fn.filereadable(dir .. "/compile_commands.json") == 1 then
              return dir
            end
          end
          return nil
        end

        -- Function to setup clangd with a compile_commands directory
        local function setup_clangd(compile_commands_dir)
          local cmd = {
            'clangd',
            '--compile-commands-dir=' .. compile_commands_dir ,
            '--completion-style=detailed',
            '--clang-tidy=1',
            '--header-insertion=never',
            '--enable-config',
          }
          vim.lsp.config.clangd = {
            capabilities = capabilities,
            on_attach = on_attach_clangd,
            cmd = cmd,
            --root_dir = util.root_pattern("compile_commands.json", ".git"), -- never had this
          }
          vim.lsp.enable('clangd')
        end

        -- Initial setup
        local compile_commands_dir = find_compile_commands_dir();
        if compile_commands_dir then
          print("Found compile commands: " .. compile_commands_dir .. "/compile_commands.json")
          setup_clangd(compile_commands_dir)
        end

        vim.api.nvim_create_user_command("ClangdSetCompileCommandsDir", function(opts)
          local dir = opts.args
          if not dir or dir == "" then
            vim.notify("Usage: :ClangdSetCompileCommandsDir <dir>", vim.log.levels.ERROR)
            return
          end
          if vim.fn.filereadable(dir .. "/compile_commands.json") ~= 1 then
            vim.notify("No compile_commands.json in " .. dir, vim.log.levels.ERROR)
            return
          end

          setup_clangd(dir)
          vim.cmd("LspStop clangd")
          vim.cmd("LspStart clangd")
        end, { nargs = 1, complete= "dir" })
        -- Other language servers: TODO

      end,
    },

    -- Color schemes (lazy-load?)
    'Mofiqul/vscode.nvim',
    {
      "navarasu/onedark.nvim",
      priority = 1000, -- make sure to load this before all the other start plugins
      config = function()
        require('onedark').setup {
          style = 'light',
          code_style = {
            comments = 'none'
          },
          -- Custom Highlights --
          colors = {
            bg0 = "#f2f0e9", -- more "normal"
            blue = "#2653b5", -- slightly darker blue
            yellow = "#984001", -- yellow to darker orange
            fg = "#212229",
          },
        }
        -- Enable theme
        require('onedark').load()
      end
    },

    -- Status line
  	{
  	  "nvim-lualine/lualine.nvim",
  	  dependencies = { "nvim-tree/nvim-web-devicons" }, -- optional, for icons
  	  config = function()
  	    require("lualine").setup({
  	      options = { theme = "nord" },
          sections = {
            lualine_a = { "mode" },
            lualine_b = { { "filename", path=1} }, -- path=1 -> relative
            lualine_c = { "diff", "diagnostics" },
            lualine_x = { "branch", "lsp_status", "filetype" },
            lualine_y = { "searchcount", "progress" },
            lualine_z = { "location" }
          },
          inactive_sections = {
            lualine_a = { },
            lualine_b = { { "filename", path=1} },
            lualine_c = { },
            lualine_x = { "filetype" },
            lualine_y = { "progress" },
            lualine_z = { "location" }
          },
  	    })
  	  end,
  	},

  },

  -- Configure any other settings here
  checker = { enabled = false }, -- Don't automatically check for updates
})

--------------------------------------------------------------------------------
-- Color Scheme
--------------------------------------------------------------------------------

-- Highlight trailing whitespaces (re-applied on every colorscheme change)
vim.api.nvim_create_autocmd("ColorScheme", {
  callback = function()
    vim.cmd [[highlight ExtraWhitespace ctermbg=red guibg=red]]
  end,
})

vim.cmd [[match ExtraWhitespace /\s\+$/]]

-- Disable trailing whitespace highlighting in terminal buffers
vim.api.nvim_create_autocmd("TermOpen", {
  callback = function() vim.fn.clearmatches() end,
})

-- custom colorscheme
vim.cmd("colorscheme custom_dark")

-- Switch between the custom light and dark colorschemes
vim.api.nvim_create_user_command('Light', 'colorscheme custom_light', { desc = 'Switch to the custom_light colorscheme' })
vim.api.nvim_create_user_command('Dark', 'colorscheme custom_dark', { desc = 'Switch to the custom_dark colorscheme' })

