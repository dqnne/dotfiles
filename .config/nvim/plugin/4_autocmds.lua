local autocmd = vim.api.nvim_create_autocmd
local augroup = vim.api.nvim_create_augroup
local map = vim.keymap.set

local hl_ops_group = augroup('highlight-ops', {})
autocmd('TextYankPost', { group = hl_ops_group, callback = function() vim.hl.hl_op({ higroup = 'IncSearch' }) end })
autocmd('TextPutPost', { group = hl_ops_group, callback = function() vim.hl.hl_op({ higroup = 'Visual' }) end })

autocmd('LspAttach', {
  group = augroup('lsp', {}),
  callback = function(ev)
    map({ 'n', 'x' }, '<leader>la', vim.lsp.buf.code_action, { buf = ev.buf })
    map('n', '<leader>li', '<cmd>Pick lsp scope="implementation"<cr>', { buf = ev.buf })
    map('n', '<leader>ln', vim.lsp.buf.rename, { buf = ev.buf })
    map('n', '<leader>lr', '<cmd>Pick lsp scope="references"<cr>', { buf = ev.buf })
    map('n', '<leader>ls', '<cmd>Pick lsp scope="workspace_symbol_live"<cr>', { buf = ev.buf })
    map('n', '<leader>lt', vim.lsp.buf.type_definition, { buf = ev.buf })

    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if client and client:supports_method('textDocument/inlayHint', ev.buf) then
      map(
        'n',
        '<leader>lh',
        function() vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled()) end,
        { buf = ev.buf, desc = 'Toggle LSP inlay hints' }
      )
    end
  end,
})

autocmd('PackChanged', {
  group = augroup('pack-hooks', {}),
  callback = function(ev)
    if ev.data.spec.name == 'nvim-treesitter' and ev.data.kind == 'update' then vim.cmd('TSUpdate') end
  end,
})

autocmd('WinEnter', {
  group = augroup('diffupdate', {}),
  callback = function()
    if vim.wo.diff then vim.cmd('diffupdate') end
  end,
})

autocmd('FileType', {
  pattern = { 'directory', 'git' },
  group = augroup('buf-delete', {}),
  callback = function(ev) vim.bo[ev.buf].bufhidden = 'delete' end,
})

autocmd('BufWinEnter', {
  group = augroup('set-wrap', {}),
  callback = function(ev)
    local filetype = vim.bo[ev.buf].filetype
    if filetype == '' then return end

    local wrap_filetypes = { 'markdown', 'text', 'typst' }
    if vim.tbl_contains(wrap_filetypes, filetype) then
      vim.wo[ev.win].wrap = true
      return
    end
    vim.wo[ev.win].wrap = false
  end,
})

autocmd('FileType', {
  group = augroup('treesitter-autostart', {}),
  callback = function(ev)
    if vim.treesitter.get_parser(ev.buf) then
      vim.treesitter.start(ev.buf)

      map({ 'n', 'x' }, '<c-/>', function() vim.treesitter.select('parent') end, { buf = ev.buf })
      map({ 'n', 'x' }, '<c-.>', function() vim.treesitter.select('child') end, { buf = ev.buf })
    end
  end,
})
