_G.Config = {}

vim.pack.add({
  'https://github.com/rafamadriz/friendly-snippets',
  'https://github.com/nvimdev/guard.nvim',
  'https://github.com/nvimdev/guard-collection',
  'https://github.com/nvim-mini/mini.nvim',
  'https://github.com/neovim/nvim-lspconfig',
  'https://github.com/nvim-treesitter/nvim-treesitter',
  'https://github.com/tpope/vim-eunuch',
  'https://github.com/tpope/vim-sleuth',
})

require('vim._core.ui2').enable({})

vim.cmd.packadd('nvim.undotree')
vim.cmd.colorscheme('minischeme')

local get_hl = vim.api.nvim_get_hl
local added_fg = get_hl(0, { name = 'Added' }).fg
local changed_fg = get_hl(0, { name = 'Changed' }).fg
local removed_fg = get_hl(0, { name = 'Removed' }).fg

local set_hl = vim.api.nvim_set_hl
set_hl(0, 'Added', { link = 'DiffAdd' })
set_hl(0, 'Changed', { link = 'DiffChange' })
set_hl(0, 'Removed', { link = 'DiffDelete' })
set_hl(0, 'diffAdded', { link = 'DiffAdd' })
set_hl(0, 'diffChanged', { link = 'Diffchange' })
set_hl(0, 'diffRemoved', { link = 'DiffDelete' })
set_hl(0, 'MiniDiffSignAdd', { fg = added_fg })
set_hl(0, 'MiniDiffSignChange', { fg = changed_fg })
set_hl(0, 'MiniDiffSignDelete', { fg = removed_fg })
