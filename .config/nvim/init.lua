vim.pack.add({
  'https://github.com/rafamadriz/friendly-snippets',
  'https://github.com/nvimdev/guard.nvim',
  'https://github.com/nvimdev/guard-collection',
  'https://github.com/nvim-mini/mini.nvim',
  'https://github.com/neovim/nvim-lspconfig',
  'https://github.com/nvim-treesitter/nvim-treesitter',
  'https://github.com/tpope/vim-dispatch',
  'https://github.com/tpope/vim-eunuch',
  'https://github.com/tpope/vim-fugitive',
  'https://github.com/tpope/vim-sleuth',
})

require('vim._core.ui2').enable({})

vim.cmd.packadd('nvim.undotree')
vim.cmd.colorscheme('minischeme')

local hl = vim.api.nvim_set_hl
hl(0, 'Added', { link = 'DiffAdd' })
hl(0, 'Changed', { link = 'DiffChange' })
hl(0, 'Removed', { link = 'DiffDelete' })
hl(0, 'diffAdded', { link = 'DiffAdd' })
hl(0, 'diffChanged', { link = 'DiffChange' })
hl(0, 'diffRemoved', { link = 'DiffDelete' })
