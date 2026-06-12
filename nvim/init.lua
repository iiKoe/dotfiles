-- Options
vim.g.mapleader = " "

vim.opt.ignorecase = true -- Ignore case in search
vim.opt.smartcase = true -- Search case sensitive when using an uppercase
vim.opt.confirm = true -- Instead of failing if a buffer is unsaved, ask

vim.opt.mouse = 'a'

vim.opt.termguicolors = true -- Enable true colors

vim.opt.number = true -- Enable line numbers

-- TAB settings
vim.opt.expandtab = true
vim.opt.tabstop = 2
vim.opt.shiftwidth = 0 -- same as tabstop
vim.opt.softtabstop = 0 -- same as tabstop
vim.opt.smarttab = true -- not strictly needed

-- Plugins
--https://www.notonlycode.org/neovim-lua-config/
--Config not finished, need to auto load stuff etc
require('user.plugins')

-- Theme
vim.cmd("colorscheme vscode")
--vim.cmd("colorscheme alabaster")
--vim.g.alabaster_dim_comments = true

-- Highlight the current line
vim.opt.cursorline = true

-- Line below the treesitter context (function signature)
vim.cmd("hi TreesitterContextBottom gui=underline guisp=Grey")
-- Default treesitter context to off (toggle map below)
--vim.cmd("TSContextDisable")
require'treesitter-context'.setup{
  enable = false
}

-- TODO: move to plugins.lua
require'nvim-treesitter.configs'.setup{
  ensure_installed = {"c", "cpp", "vim", "vimdoc", "markdown", "markdown_inline", "llvm", "tablegen", "bash", "python", "query"},
  sync_install = true,

  highligh = {
    enable = true,
  }
}

-- Scroll before reaching the end of the buffer
vim.cmd("set scrolloff=8")

-- Mappings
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

-- Split movement
nmap("<c-j>", "<c-w>j")
nmap("<c-k>", "<c-w>k")
nmap("<c-l>", "<c-w>l")
nmap("<c-h>", "<c-w>h")

-- Misc bindings
--nmap("<Leader>r", ":nohl<CR>") -- disable highlights

-- Tabs
nmap("H", ":tabp<CR>")
nmap("L", ":tabn<CR>")
nmap("<Leader>t", ":tabnew<CR>")
nmap("<Leader>T", ":tabclose<CR>")
--nmap("<Leader>q", ":tabclose<CR>")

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

-- NvimTree plugin
nmap("<Leader>N", ":NvimTreeToggle<CR>")

-- Hop (easymotion alternative) movement
nmap("<Leader>h", ":HopWordCurrentLineBC<CR>") -- Move left
nmap("<Leader>l", ":HopWordCurrentLineAC<CR>") -- Move right
nmap("<Leader>j", ":HopLineAC<CR>") -- Move down
nmap("<Leader>k", ":HopLineBC<CR>") -- Move up

-- Formatter
--nmap("<Leader>fm", ":Neoformat<CR>") -- not needed??
-- vmap("<Leader>fm", ":Neoformat<CR>") -- TODO: this is bad with indentation...
--nmap("<Leader>fm", ":lua vim.lsp.buf.format()<CR>")
--vmap("<Leader>fm", ":lua vim.lsp.buf.format()<CR>") -- TODO: why does this not work for a visual selection?

-- Search files
--nmap("<c-p>", ":Telescope find_files<CR>")
--nmap("<c-p>", ":lua require('telescope.builtin').find_files(require('telescope.themes').get_dropdown{previewer=false})<CR>")
nmap("<c-p>", ":lua require('telescope.builtin').find_files()<CR>")
nmap("<Leader><c-p>", ":lua require('telescope.builtin').find_files({cwd = require('telescope.utils').buffer_dir() })<CR>")

-- These should be project specific
nmap("<Leader><Leader>l", ":lua require('telescope.builtin').find_files({ search_dirs={'llvm/lib','llvm/include'} }) <CR>")
nmap("<Leader><Leader>c", ":lua require('telescope.builtin').find_files({ search_dirs={'clang/lib','clang/include'} }) <CR>")
nmap("<Leader><Leader>p", ":lua require('telescope.builtin').find_files({ search_dirs={'llvm/lib', 'llvm/include', 'clang/lib','clang/include'} }) <CR>") -- in

-- Navigate files
nmap("<Leader>fo", ":lua require('telescope').extensions.file_browser.file_browser({initial_mode = 'normal'})<CR>")
nmap("<Leader>fb", ":lua require('telescope').extensions.file_browser.file_browser({initial_mode = 'normal', path='%:p:h', select_buffer=true})<CR>")

-- Create the :Open command that launches the file browser at some location
vim.api.nvim_create_user_command(
'Open',
function(opts)
  require('telescope').extensions.file_browser.file_browser({
    initial_mode = 'normal',
    hide_parent_dir = true, 
    path=opts.args
  })
end,
{ nargs = 1, complete = 'file'}
)

-- Create the Zoom command that toggles zoom of the current buffer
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
-- Map zoom
nmap("<Leader>z", ":Zoom<CR>")

-- Create the :cwd command that changes the pwd to the directory containing the current file
vim.api.nvim_create_user_command('Cwd', 'cd %:h', {})

-- Navigate buffers
nmap("<Leader>be", ":lua require('telescope.builtin').buffers({ sort_mru = true, ignore_current_buffer = false })<CR>")

-- Live grep search
-- nmap("<c-f>", ":lua require('telescope.builtin').live_grep()<CR>")
-- TODO: is the arg verison always just better for me?
nmap("<c-f>", ":lua require('telescope').extensions.live_grep_args.live_grep_args()<CR>")

-- project specific searches
nmap("<Leader><Leader>fl", ":lua require('telescope').extensions.live_grep_args.live_grep_args({ search_dirs = {'llvm/lib', 'llvm/include'} })<CR>")   -- llvm
nmap("<Leader><Leader>fc", ":lua require('telescope').extensions.live_grep_args.live_grep_args({ search_dirs = {'clang/lib', 'clang/include'} })<CR>") -- clang
nmap("<Leader><Leader>fp", ":lua require('telescope').extensions.live_grep_args.live_grep_args({ search_dirs = {'llvm/lib', 'llvm/include', 'clang/lib', 'clang/include'} })<CR>") -- main project files

--nmap("<c-f>", ":lua require('telescope.builtin').live_grep({additional_args={-i})<CR>") -- smart case by default??
--nmap("<c-F>", ":lua require('telescope.builtin').live_grep()<CR>") -- case sensitive, smart-case by default??

-- Quickfix search
nmap("<c-q>", ":lua require('telescope.builtin').quickfix()<CR>")

-- Changed files
nmap("<Leader>S", ":lua require('telescope.builtin').git_status()<CR>")

-- Resume last telescope window
nmap("<Leader>o", ":lua require('telescope.builtin').resume()<CR>")

-- Diff view
nmap("<Leader>D", ":DiffviewOpen<CR>")

-- Symbols in the current buffer
nmap("<Leader>s", ":lua require('telescope.builtin').lsp_document_symbols()<CR>")

-- References to the current symbol
nmap("gr", ":lua require('telescope.builtin').lsp_references()<CR>")

-- Toggle treesitter context
nmap("<Leader>C", ":TSContext toggle<CR>")

-- Terminal
vim.keymap.set('t', '<Esc>', [[<C-\><C-n>]]) -- :tnoremap -> exit the terminal with esc
nmap("<Leader>a", ":ToggleTerm<CR>")

-- Repeat the last command in the terminal
nmap("<Leader>r", ":TermExec cmd='!!'<CR>") -- run the last command in the terminal

-- Git
--nmap("<Leader>gg", ":LazyGit<CR>")

-- Copy the GitLab url for the current line
nmap("<Leader>L", ":lua require('git-link.main').copy_line_url()<CR>")

-- Git signs (changed lines) next and prev
nmap("gn", ":Gitsigns nav_hunk next<CR>")
nmap("gp", ":Gitsigns nav_hunk prev<CR>")
nmap("gP", ":Gitsigns preview_hunk<CR>")
vmap("gP", ":Gitsigns preview_hunk<CR>") -- visual

-- vim-interesting-words - <Leader>k remap
-- The default keybindings (<Leader> k) conflicts with the default easymotion bindings
nmap("<leader>m", ":call InterestingWords('n')<CR>")
vmap("<leader>m", ":call InterestingWords('v')<CR>")
nmap("<leader>M", ":call UncolorAllWords()<CR>")

-- Toggle between paste mode
local system_clipboard_toggle = false
function SystemClipboardToggle()
    if system_clipboard_toggle then
        system_clipboard_toggle = false
        vim.cmd("set nopaste")
        vim.cmd("set clipboard-=unnamedplus")
        print("VIM clipbard")
    else
        system_clipboard_toggle = true
        vim.cmd("set paste")
        vim.cmd("set clipboard^=unnamedplus")
        print("System clipboard")
    end
end
nmap("<leader>p", ":lua SystemClipboardToggle()<CR>")

-- Copy to system clipboard
vmap("<leader>c", "\"*y")

--- Plugin configurations
local _, _ = pcall(require, 'autocomplete.setup')

local _, _ = pcall(require, 'lspconfig')

local ok, nvim_tree = pcall(require, 'nvim-tree')
if ok then
  nvim_tree.setup {
    open_on_tab         = true,
    git = {
        ignore = false,
    },
  }
end

local ok, hop = pcall(require, 'hop')
if ok then
  hop.setup { keys='asdfghjkl;qwertyuiopzxcvbnm' }
end

-- Load per-project config (this should now be secure??)
vim.o.exrc = true

