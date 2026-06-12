local fn = vim.fn

-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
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


-- Install your plugins here
require("lazy").setup({
  spec = {
    -- Plugins
    --'wbthomason/packer.nvim', -- Have packer manage itself
    
    -- Theme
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

    "nvim-lua/popup.nvim", -- An implementation of the Popup API from vim in Neovim
    "nvim-lua/plenary.nvim", -- Useful lua functions used ny lots of plugins

    -- File exlorer
    {
      'kyazdani42/nvim-tree.lua',
      dependencies = {
        'kyazdani42/nvim-web-devicons', -- optional, for file icon
      },
    },

    -- Autocomplete
    'neovim/nvim-lspconfig', -- Collection of configurations for the built-in LSP client
    --use 'williamboman/nvim-lsp-installer' -- A installer for LSP servers
    --use 'glepnir/lspsaga.nvim' -- A LSP plugin for a UI
    'hrsh7th/cmp-nvim-lsp', -- TODO: do I need this?
    'hrsh7th/nvim-cmp',
    'hrsh7th/cmp-buffer',
    'hrsh7th/cmp-path',
    'hrsh7th/cmp-cmdline',

    --use 'hrsh7th/vim-vsnip'
    --use 'hrsh7th/cmp-vsnip'

    --use 'L3MON4D3/LuaSnip'
    --use 'saadparwaiz1/cmp_luasnip'
    
    -- Treesitter
    {
      'nvim-treesitter/nvim-treesitter',
      build = ':TSUpdate',
    },

    -- Context info (e.g., function name)
    'nvim-treesitter/nvim-treesitter-context',

    -- Code formatting
    'sbdchd/neoformat',

    -- Easymotion
    'smoka7/hop.nvim',

    {
        'nvim-telescope/telescope.nvim',
        --tag = '0.1.8',
        dependencies = {
          {
            'nvim-lua/plenary.nvim'
          },
          {
            "nvim-telescope/telescope-live-grep-args.nvim" ,
          },
          {
            'nvim-telescope/telescope-fzf-native.nvim',
            build = 'make',
          },
          {
            "nvim-telescope/telescope-file-browser.nvim",
          },
        },
        config = function()
          local telescope = require('telescope')

          -- setup telescope
          telescope.setup({
            extensions = {
              live_grep_args = {
                mappings = {
                  i = {
                    ["<C-i>"] = require("telescope-live-grep-args.actions").quote_prompt({ postfix = " --iglob " }),
                    -- freeze the current list and start a fuzzy search in the frozen list -- TODO: Why does this not work??
                    --["<C-s>"] = require("telescope-live-grep-args.actions").to_fuzzy_refine,
                  },
                },
              },
            },
          })

          -- load the extension
          telescope.load_extension('live_grep_args')
          telescope.load_extension('fzf')
          telescope.load_extension('file_browser')
        end
    },

    -- Better find (for telescope)
    'sharkdp/fd',

    -- Bufexplorer
    -- 'jlanzarotta/bufexplorer',

    -- Fugitive (git)
    'tpope/vim-fugitive',

    -- Diff view (git)
    'sindrets/diffview.nvim',

    -- gitsigns (git changes next to lines etc.)
    'lewis6991/gitsigns.nvim',

    -- Terminal
    {'akinsho/toggleterm.nvim', version = "*", config = true},
    -- {
    --   "akinsho/toggleterm.nvim",
    --   tag = '*',
    --   config = function()
    --     require("toggleterm").setup()
    --   end
    -- },

    -- Get GitLab url for line
    'juacker/git-link.nvim',

    -- Some helpers, added for 'zoom()' (zoom a buffer)
    { 'nvim-mini/mini.misc', version = false },

    -- Highlight multiple words
    -- Note: this is a vim plugin
    'lfv89/vim-interestingwords',

    -- Colorscheme
    'Mofiqul/vscode.nvim',
    'p00f/alabaster.nvim',
    },
    -- Configure any other settings here
    -- Automatically check for plugin updates
    checker = { enabled = true },
})

