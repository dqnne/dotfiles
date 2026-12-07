require('mini.ai').setup()
require('mini.align').setup()
require('mini.completion').setup()
require('mini.icons').setup()
require('mini.operators').setup()
require('mini.pairs').setup()
require('mini.sessions').setup()
require('mini.statusline').setup()
require('mini.surround').setup()

local extra = require('mini.extra')
extra.setup()

local hipatterns = require('mini.hipatterns')
hipatterns.setup({
  highlighters = {
    hex_color = hipatterns.gen_highlighter.hex_color(),
  },
})

local snippets = require('mini.snippets')
snippets.setup({ snippets = { snippets.gen_loader.from_lang() } })

local pick = require('mini.pick')
pick.setup({
  window = {
    config = function() return { border = 'solid', height = math.floor(vim.o.lines / 3), width = vim.o.columns } end,
  },
})

vim.ui.select = pick.ui_select

pick.registry.nvim = function() return pick.builtin.files(nil, { source = { cwd = vim.fn.stdpath('config') } }) end

local wipeout_cur = function() vim.api.nvim_buf_delete(pick.get_picker_matches().current.bufnr, { force = true }) end

local buffer_mappings = { wipeout = { char = '<c-d>', func = wipeout_cur } }

pick.registry.buffers = function() return pick.builtin.buffers(nil, { mappings = buffer_mappings }) end

local yank_text = function(text)
  local unnamed = vim.o.clipboard:find('unnamed')
  local unnamedplus = vim.o.clipboard:find('unnamedplus')
  if unnamed then vim.fn.setreg('*', text) end
  if unnamedplus then vim.fn.setreg('+', text) end
  if not (unnamed or unnamedplus) then vim.fn.setreg('"', text) end
end

local git_normalize_range = function(line1, line2, git_dir, git_relpath)
  local output = vim
    .system({ 'git', 'diff', 'HEAD', '-U0', '--color=never', git_relpath }, { cwd = git_dir, text = true })
    :wait().stdout
  assert(output, 'Could not get git diff output.')

  local a1, a2 = line1, line2
  for s in vim.gsplit(output, '\n', { plain = true }) do
    local c1, s2, c2 = string.match(s, '^@@ %-%d+,?(%d*) %+(%d+),?(%d*) @@')
    if s2 then
      local start2 = tonumber(s2)
      local count1 = c1 and tonumber(c1) or 1
      local count2 = c2 and tonumber(c2) or 1
      local diff = count2 - count1
      local end2 = start2 + math.max(0, count2 - 1)

      if start2 > line2 then
        break
      elseif line1 > end2 then
        a1 = a1 - diff
        a2 = a2 - diff
      elseif line1 <= end2 and line1 >= start2 and line2 > end2 then
        a1 = a1 - diff + (end2 - line1)
        a2 = a2 - diff
      elseif line1 < start2 and line2 > end2 then
        a2 = a2 - diff
      elseif line1 < start2 and line2 >= start2 and line2 <= end2 then
        a2 = a2 - diff + (end2 - line2)
      elseif line1 >= start2 and line1 < end2 and line2 <= end2 then
        return 0, 0
      end
    end
  end
  return a1, a2
end

pick.registry.git_commits = function(local_opts)
  local git_dir = vim.fs.root(local_opts.path or 0, '.git')
  assert(git_dir, 'Git root not found.')
  local git_relpath = local_opts.path and vim.fs.relpath(git_dir, local_opts.path)

  local range = nil
  if local_opts.line1 and local_opts.line2 and git_relpath then
    local line1, line2 = git_normalize_range(local_opts.line1, local_opts.line2, git_dir, git_relpath)
    if not (line1 > 0 and line2 > 0) then
      vim.notify('Lines in range have no history.')
      return
    end
    range = line1 .. ',' .. line2 .. ':' .. git_relpath
  end

  local match_exact = function(stritems, inds, query)
    local prompt_pattern = vim.pesc(table.concat(query))
    local f = function(i) return stritems[i]:find(prompt_pattern) ~= nil end
    return vim.tbl_filter(f, inds)
  end
  local preview = function(buf_id, item)
    vim.api.nvim_buf_call(buf_id, function()
      vim.schedule(
        function() vim.api.nvim_cmd({ cmd = 'Git', args = { '++curwin show ' .. item:match('^(%x+)') } }) end
      )
    end)
  end
  local choose = function(item)
    local win_target = pick.get_picker_state().windows.target
    vim.api.nvim_win_call(win_target, function()
      vim.schedule(
        function() vim.api.nvim_cmd({ cmd = 'Git', args = { '++curwin show ' .. item:match('^(%x+)') } }) end
      )
    end)
  end
  local diff_commit = function()
    local commit = pick.get_picker_matches().current:match('^(%x+)')
    pick.stop()
    vim.schedule(
      function() vim.api.nvim_cmd({ cmd = 'Git', args = { 'difftool -y ' .. commit .. '~..' .. commit } }) end
    )
  end

  local command = { 'git', 'log', '--format=format:%h %s' }
  if range then
    table.insert(command, '--no-patch')
    table.insert(command, '-L ' .. range)
  elseif git_relpath then
    table.insert(command, '--')
    table.insert(command, git_relpath)
  end
  local name = string.format('Git commits (%s)', range or git_relpath or 'all')
  local source = { name = name, cwd = git_dir, match = match_exact, preview = preview, choose = choose }

  return pick.builtin.cli({ command = command }, {
    source = source,
    mappings = {
      yank = { char = '<c-y>', func = function() yank_text(pick.get_picker_matches().current:match('^(%x+)')) end },
      diff = { char = '<c-d>', func = diff_commit },
    },
  })
end

pick.registry.files = function(local_opts)
  return pick.builtin.files(local_opts, {
    mappings = {
      yank = { char = '<c-y>', func = function() yank_text(pick.get_picker_matches().current) end },
    },
  })
end

vim.api.nvim_create_user_command(
  'GpLog',
  function(args) pick.registry.git_commits({ line1 = args.line1, line2 = args.line2, path = vim.fn.expand('%') }) end,
  { range = true }
)

vim.api.nvim_create_user_command('YankRef', function(args)
  local path = vim.fn.expand('%')
  if args.count == -1 then
    yank_text(path)
  elseif args.line1 == args.line2 then
    yank_text(path .. '#L' .. args.line1)
  else
    yank_text(path .. '#L' .. args.line1 .. '-' .. args.line2)
  end
end, { range = true })

require('nvim-treesitter').install({ 'comment', 'diff', 'regex' })

require('conform').setup({
  formatters_by_ft = {
    lua = { 'stylua' },
    python = { 'ruff_format' },
  },
})

vim.api.nvim_create_user_command('Format', function(args)
  local range = nil
  if args.count ~= -1 then
    local end_line = vim.api.nvim_buf_get_lines(0, args.line2 - 1, args.line2, true)[1]
    range = {
      start = { args.line1, 0 },
      ['end'] = { args.line2, end_line:len() },
    }
  end
  require('conform').format({ async = true, lsp_format = 'fallback', range = range })
end, { range = true })
