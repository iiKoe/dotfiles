local fn = vim.fn

-- Automatically install packer
local install_path = fn.stdpath('data')..'/site/pack/packer/start/packer.nvim'
if fn.empty(fn.glob(install_path)) > 0 then
  PACKER_BOOTSTRAP = fn.system({'git', 'clone', '--depth', '1', 'https://github.com/wbthomason/packer.nvim', install_path})
  print("Installing packer close and reopen Neovim...")
  return
end

-- Autocommand that reloads neovim whenever you save the plugins.lua file
vim.cmd([[
  augroup packer_user_config
    autocmd!
    autocmd BufWritePost plugins.lua source <afile> | PackerSync
  augroup end
]])

-- Use a protected call so we don't error out on first use
local status_ok, packer = pcall(require, "packer")
if not status_ok then
  return
end

-- Have packer use a popup window
packer.init({
    display = {
      open_fn = function()
        return require('packer.util').float({ border = 'single' })
      end
    }
  }
)

-- Install your plugins here
return packer.startup(function(use)
  -- My plugins here
  use 'wbthomason/packer.nvim' -- Have packer manage itself

  use "nvim-lua/popup.nvim" -- An implementation of the Popup API from vim in Neovim
  use "nvim-lua/plenary.nvim" -- Useful lua functions used ny lots of plugins

  -- File exlorer
  use {
    'kyazdani42/nvim-tree.lua',
    requires = {
      'kyazdani42/nvim-web-devicons', -- optional, for file icon
    },
  }

  -- Autocomplete
  use 'neovim/nvim-lspconfig' -- Collection of configurations for the built-in LSP client
  --use 'williamboman/nvim-lsp-installer' -- A installer for LSP servers
  --use 'glepnir/lspsaga.nvim' -- A LSP plugin for a UI
  use 'hrsh7th/cmp-nvim-lsp' -- TODO: do I need this?
  use 'hrsh7th/nvim-cmp'
  use 'hrsh7th/cmp-buffer'
  use 'hrsh7th/cmp-path'
  use 'hrsh7th/cmp-cmdline'

  --use 'hrsh7th/vim-vsnip'
  --use 'hrsh7th/cmp-vsnip'

  --use 'L3MON4D3/LuaSnip'
  --use 'saadparwaiz1/cmp_luasnip'
  
  -- Treesitter
  use 'nvim-treesitter/nvim-treesitter'

  -- Context info (e.g., function name)
  use 'nvim-treesitter/nvim-treesitter-context'

  -- Code formatting
  use 'sbdchd/neoformat'

  -- Easymotion
  use {
    'smoka7/hop.nvim',
    --branch = 'v1', -- optional but strongly recommended
    --config = function()
    --  -- you can configure Hop the way you like here; see :h hop-config
    --  require'hop'.setup { keys='asdfghjkl;qwertyuiopzxcvbnm' }
    --end
  }

  use {
      'nvim-telescope/telescope.nvim',
      tag = '0.1.8',
      requires = { {'nvim-lua/plenary.nvim'} }
  }

  -- Better find (for telescope)
  use 'sharkdp/fd'

  -- Bufexplorer
  use 'jlanzarotta/bufexplorer'

  -- Fugitive (git)
  use 'tpope/vim-fugitive'

  -- Diff view (git)
  use 'sindrets/diffview.nvim'

  -- gitsigns (git changes next to lines etc.)
  use 'lewis6991/gitsigns.nvim'

  -- Terminal
  use {
    "akinsho/toggleterm.nvim",
    tag = '*',
    config = function()
      require("toggleterm").setup()
    end
  }

  -- Get GitLab url for line
  use 'juacker/git-link.nvim'

  -- Highlight multiple words
  -- Note: this is a vim plugin
  use 'lfv89/vim-interestingwords'

  -- Colorscheme
  use 'Mofiqul/vscode.nvim'
  use 'p00f/alabaster.nvim'

  -- Automatically set up your configuration after cloning packer.nvim
  -- Put this at the end after all plugins
  if PACKER_BOOTSTRAP then
    require('packer').sync()
  end

end)

