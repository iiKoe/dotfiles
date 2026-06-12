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
    'wbthomason/packer.nvim', -- Have packer manage itself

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
    'nvim-treesitter/nvim-treesitter',

    -- Context info (e.g., function name)
    'nvim-treesitter/nvim-treesitter-context',

    -- Code formatting
    'sbdchd/neoformat',

    -- Easymotion
    'smoka7/hop.nvim',

    {
        'nvim-telescope/telescope.nvim',
        --tag = '0.1.8',
        dependencies = { {'nvim-lua/plenary.nvim'} }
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

