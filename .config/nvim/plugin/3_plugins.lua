---@diagnostic disable:undefined-global

require('mini.ai').setup()
require('mini.align').setup()
require('mini.bracketed').setup()
require('mini.completion').setup()
require('mini.diff').setup()
require('mini.extra').setup()
require('mini.git').setup()
require('mini.hipatterns').setup()
require('mini.icons').setup()
require('mini.operators').setup()
require('mini.pairs').setup()
require('mini.pick').setup()
require('mini.sessions').setup()
require('mini.snippets').setup()
require('mini.statusline').setup()
require('mini.surround').setup()

-- stylua: ignore
MiniHipatterns.setup({
  highlighters = {
    fixme = { pattern = '%f[%w]()FIXME()%f[%W]', group = 'MiniHipatternsFixme' },
    hack  = { pattern = '%f[%w]()HACK()%f[%W]',  group = 'MiniHipatternsHack'  },
    todo  = { pattern = '%f[%w]()TODO()%f[%W]',  group = 'MiniHipatternsTodo'  },
    note  = { pattern = '%f[%w]()NOTE()%f[%W]',  group = 'MiniHipatternsNote'  },
    hex_color = MiniHipatterns.gen_highlighter.hex_color(),
  },
})

MiniSnippets.setup({ snippets = { MiniSnippets.gen_loader.from_lang() } })

MiniPick.setup({
  window = {
    config = function() return { border = 'solid', height = math.floor(vim.o.lines / 3), width = vim.o.columns } end,
  },
})

vim.ui.select = MiniPick.ui_select

MiniPick.registry.arglist = function() return MiniPick.start({ source = { items = vim.fn.argv, name = 'Arglist' } }) end

MiniPick.registry.nvim = function() return MiniPick.builtin.files(nil, { source = { cwd = vim.fn.stdpath('config') } }) end

MiniPick.registry.git_commits = function(local_opts)
  local match_exact = function(stritems, inds, query)
    local prompt, querytick = vim.pesc(table.concat(query)), MiniPick.get_querytick()
    local f = function()
      local res = {}
      for _, ind in ipairs(inds) do
        local should_stop = not MiniPick.poke_is_picker_active() or MiniPick.get_querytick() ~= querytick
        if should_stop then return end

        if stritems[ind]:find(prompt) ~= nil then table.insert(res, ind) end
      end

      MiniPick.set_picker_match_inds(res)
    end

    coroutine.resume(coroutine.create(f))
  end

  return MiniExtra.pickers.git_commits(local_opts, { source = { match = match_exact } })
end

local normalize_range_lines = function(buf_text, ref_text, range_start, range_end)
  local line1, line2 = math.min(range_start, range_end), math.max(range_start, range_end)

  ---@type table
  ---@diagnostic disable-next-line:assign-type-mismatch
  local diff_indices = vim.text.diff(ref_text, buf_text, { ctxlen = 0, result_type = 'indices' })

  local res1, res2 = line1, line2
  for _, hunk in ipairs(diff_indices) do
    local _, count_a, start_b, count_b = unpack(hunk)
    if count_b == 0 then start_b = start_b + 1 end
    local delta = count_b - count_a
    local end_b = start_b + count_b - 1

    if start_b > line2 then break end

    if line1 > end_b then
      res1 = res1 - delta
      res2 = res2 - delta
    else
      if line1 < start_b then
        if line2 > end_b then
          res2 = res2 - delta
        else
          res2 = res2 - (line2 + start_b + 1)
        end
      else
        if line2 > end_b then
          res1 = res1 - delta + (end_b - line1 + 1)
          res2 = res2 - delta
        else
          return 0, 0
        end
      end
    end
  end

  return res1, res2
end

Config.show_at_cursor = function()
  local cword = vim.fn.expand('<cword>')
  local is_commit = string.find(cword, '^%x%x%x%x%x%x%x+$') ~= nil
  if is_commit then return vim.api.nvim_cmd({ cmd = 'Git', args = { 'show', cword } }) end

  local realpath = vim.uv.fs_realpath(vim.api.nvim_buf_get_name(0))
  if not realpath then return MiniGit.show_at_cursor() end

  local git_root = vim.fs.root(realpath, '.git')
  local relpath = git_root and vim.fs.relpath(git_root, realpath)
  if not relpath then return vim.notify('File is not in a git repo.', vim.log.levels.WARN) end

  local head_text = vim.system({ 'git', 'show', 'HEAD:' .. relpath }, { cwd = git_root, text = true }):wait().stdout

  local buf_lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local buf_text = table.concat(buf_lines, '\n') .. '\n'

  local range_start, range_end = vim.fn.line('.'), vim.fn.line('v')
  local adjusted_start, adjusted_end = normalize_range_lines(buf_text, head_text, range_start, range_end)
  if not (adjusted_start > 0 and adjusted_end > 0) then return vim.notify('Lines in range have no history.') end

  local range_flag = string.format('-L%d,%d:%s', adjusted_start, adjusted_end, relpath)
  vim.api.nvim_cmd({ cmd = 'Git', args = { 'log', range_flag } })
end

vim.g.guard_config = { fmt_on_save = false, lsp_as_default_formatter = true, save_on_fmt = false }

vim.cmd.lua({
  [[
local ft = require('guard.filetype')
ft('lua'):fmt('stylua')
ft('python'):fmt('ruff')
]],
  mods = { silent = true },
})
