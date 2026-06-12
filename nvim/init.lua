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

--------------------------------------------------------------------------------
-- General commands
--------------------------------------------------------------------------------

-- Change the pwd to the directory containing the current file
vim.api.nvim_create_user_command('Cwd', 'cd %:h', {})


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

-- :tnoremap -> exit the terminal with esc
vim.keymap.set('t', '<Esc>', [[<C-\><C-n>]])

-- Copy to system clipboard
vmap("<leader>c", "\"*y")

-- Toggle between paste mode
nmap("<leader>p", ":lua TogglePaste()<CR>")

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
    {
      "nvim-treesitter/nvim-treesitter",
      build = ":TSUpdate", -- ensures parsers are updated on install/update
      config = function()
        require("nvim-treesitter.configs").setup({
          ensure_installed = {
            "c", "cpp", "vim", "vimdoc", "markdown", "markdown_inline",
            "llvm", "tablegen", "bash", "python", "query", "tablegen",
          },
          highlight = { enable = true },
        })
      end,
    },

    -- Context info (e.g., function name) (not lazy loaded)
    {
      'nvim-treesitter/nvim-treesitter-context',
      dependencies = { "nvim-treesitter/nvim-treesitter" },
      config = function()
        require'treesitter-context'.setup{
          enable = false, -- disable by default
        }
        nmap("<Leader>C", "<cmd>TSContext toggle<CR>") -- toggle context

        -- Line below the treesitter context (function signature)
        vim.cmd("hi TreesitterContextBottom gui=underline guisp=Grey")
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
    {
      'tpope/vim-fugitive',
      cmd = {
        "Git", "G", "Gdiffsplit", "Gread", "Gwrite", "Ggrep", "GMove",
        "GDelete", "GBrowse",
      },
      keys = {
        { "gG", "<cmd>:Git<CR>" },
        { "gC", "<cmd>:Git commit<CR>" },
        { "gS", "<cmd>:Git status<CR>" },
        { "gL", "<cmd>:Git log -n 20<CR>" }, -- opening the entire log is not a good fit, use the terminal
      }
    },

    -- Git signs and buffer navigation (git changes next to lines etc.).
    -- Always load it, as it decorates the buffer.
    {
      'lewis6991/gitsigns.nvim',
      config = function()
        nmap("gn", "<cmd>Gitsigns nav_hunk next<CR>")
        nmap("gp", "<cmd>Gitsigns nav_hunk prev<CR>")

        nmap("gP", "<cmd>Gitsigns preview_hunk<CR>")
        vmap("gP", "<cmd>Gitsigns preview_hunk<CR>") -- visual

        nmap("gs", "<cmd>Gitsigns stage_hunk<CR>")
        vmap("gs", "<cmd>Gitsigns stage_hunk<CR>") -- visual

        nmap("gb", "<cmd>Gitsigns blame_line<CR>")
        nmap("gB", "<cmd>Gitsigns blame<CR>")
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
        { "<Leader>a", "<cmd>ToggleTerm<CR>" },
        { "<Leader>r", "<cmd>TermExec cmd='!!'<CR>" }, -- re-run the last command in the terminal
      },
      config = function()
        require("toggleterm").setup({
          -- config here
        })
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

        -- Changed files
        { "<Leader>S", function() require("telescope.builtin").git_status() end },

        -- Resume last telescope window
        { "<Leader>o", function() require("telescope.builtin").resume() end },

        -- [LSP] Symbols in the current buffer
        { "<Leader>s", function() require("telescope.builtin").lsp_document_symbols() end },

        -- [LSP] References to the current symbol
        { "gr", function() require("telescope.builtin").lsp_references() end },

        -- Navigate files
        { "<Leader>fo", function() require("telescope").extensions.file_browser.file_browser({initial_mode = 'normal'}) end },
        { "<Leader>fb", function() require("telescope").extensions.file_browser.file_browser({initial_mode = 'normal', path='%:p:h', select_buffer=true}) end },

        -- Live grep search
        { "<c-f>", function() require("telescope").extensions.live_grep_args.live_grep_args() end },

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

    -- Autocomplete (always load)
    {
      "hrsh7th/nvim-cmp",
      dependencies = {
        "hrsh7th/cmp-nvim-lsp",
        "hrsh7th/cmp-buffer",
        "hrsh7th/cmp-path",
        "hrsh7th/cmp-cmdline",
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
            -- { name = "vsnip" }, -- NO SNIPPETS FOR NOW
            { name = "path" },
            { name = "buffer", keyword_length = 5 }, -- suggest after # chars
          },

          -- other cmp config...
        })

        -- Optional: cmdline completion
        cmp.setup.cmdline(":", {
          sources = { { name = "cmdline", keyword_length = 4 } }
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
          vim.api.nvim_buf_set_keymap(bufnr, 'n', '<Leader>i', '<cmd>lua vim.lsp.buf.hover()<CR>', opts)
          vim.api.nvim_buf_set_keymap(bufnr, 'n', '<Leader>D', '<cmd>lua vim.lsp.buf.type_definition()<CR>', opts) -- might as well use gd?
          vim.api.nvim_buf_set_keymap(bufnr, 'n', '<Leader>A', '<cmd>lua vim.lsp.buf.code_action()<CR>', opts)
          vim.api.nvim_buf_set_keymap(bufnr, 'n', '<Leader>R', '<cmd>lua vim.lsp.buf.rename()<CR>', opts)
          vim.api.nvim_buf_set_keymap(bufnr, 'n', 'gR', '<cmd>lua vim.lsp.buf.references()<CR>', opts)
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

        -- Only setup clangd if compile_commands.json is found
        local compile_commands_dir = find_compile_commands_dir()
        if compile_commands_dir then
          vim.lsp.config.clangd = {
            capabilities = capabilities,
            on_attach = on_attach_clangd,
            cmd = {
              'clangd',
              '--compile-commands-dir=' .. compile_commands_dir ,
              '--completion-style=detailed',
              '--clang-tidy=1',
              '--header-insertion=never',
              '--enable-config'
            },
            --root_dir = util.root_pattern("compile_commands.json", ".git"), -- never had this
          }
          vim.lsp.enable('clangd')
        end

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
            lualine_b = { "branch", "diff", "diagnostics" },
            lualine_c = { "filename" },
            lualine_x = { "searchcount", "lsp_status", "encoding", "fileformat", "filetype" },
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
vim.cmd("colorscheme vscode")
