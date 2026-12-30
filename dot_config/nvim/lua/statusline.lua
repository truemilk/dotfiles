-- Status line: mode, git and file on the left; search, diagnostics, LSP and position on the right
local group = vim.api.nvim_create_augroup('user-statusline', { clear = true })

vim.o.laststatus = 3 -- one bar for the whole screen instead of one per split
vim.o.showmode = false -- the bar already shows the mode...
vim.opt.shortmess:append('S') -- ...and the search count
vim.o.statusline = '%{%v:lua.get_statusline()%}'
vim.g.qf_disable_statusline = 1 -- stop the quickfix window from replacing it

local stl_modes = { -- keyed by the first character of mode()
  n = { 'NORMAL', 'StlNormal' },
  i = { 'INSERT', 'StlInsert' },
  v = { 'VISUAL', 'StlVisual' },
  V = { 'V-LINE', 'StlVisual' },
  ['\22'] = { 'V-BLOCK', 'StlVisual' }, -- CTRL-V
  s = { 'SELECT', 'StlVisual' },
  S = { 'S-LINE', 'StlVisual' },
  ['\19'] = { 'S-BLOCK', 'StlVisual' }, -- CTRL-S
  R = { 'REPLACE', 'StlReplace' },
  c = { 'COMMAND', 'StlCommand' },
  r = { 'PROMPT', 'StlCommand' },
  ['!'] = { 'SHELL', 'StlCommand' },
  t = { 'TERMINAL', 'StlCommand' },
}

local function stl_highlights() -- borrow colors from the colorscheme
  local text = vim.api.nvim_get_hl(0, { name = 'Normal', link = false }).bg
  for name, source in pairs({
    StlNormal = 'Function', StlInsert = 'String', StlVisual = 'Keyword',
    StlReplace = 'DiagnosticError', StlCommand = 'Constant',
  }) do
    local color = vim.api.nvim_get_hl(0, { name = source, link = false }).fg
    vim.api.nvim_set_hl(0, name, { fg = text, bg = color, bold = true })
  end
  vim.api.nvim_set_hl(0, 'WinSeparator', { link = 'Comment' }) -- carbonfox's is nearly invisible
end
stl_highlights()
vim.api.nvim_create_autocmd('ColorScheme', { group = group, callback = stl_highlights })

-- The result is parsed as a format string, so a branch or directory named '%{...}' would
-- run as code. Pass all outside text through esc().
local function esc(text) return (text:gsub('%%', '%%%%')) end
local function color(hl, text) return '%$' .. hl .. '$' .. text .. '%*' end -- keeps the bar's background

local function stl_git(wide)
  local git = vim.b.gitsigns_status_dict
  if not git or (git.head or '') == '' then return '' end
  local parts = { color('Keyword', '\u{e0a0} ' .. esc(git.head)) }
  if wide then
    for _, c in ipairs({ { 'added', '+', 'GitSignsAdd' }, { 'changed', '~', 'GitSignsChange' },
      { 'removed', '-', 'GitSignsDelete' } }) do
      local count = git[c[1]] or 0
      if count > 0 then table.insert(parts, color(c[3], c[2] .. count)) end
    end
  end
  return table.concat(parts, ' ')
end

local function stl_file()
  local ft, bt = vim.bo.filetype, vim.bo.buftype
  local name = '%f'
  if ft == 'oil' then
    local dir = require('oil').get_current_dir()
    if dir then name = esc(vim.fn.fnamemodify(dir, ':~')) end
  elseif bt == 'help' then
    name = '%t'
  elseif bt == 'quickfix' then
    name = '%q'
  elseif ft == 'fzf' then
    name = 'fzf'
  elseif bt == 'terminal' then
    name = "terminal %{v:lua.require'vim._core.util'.term_exitcode()}"
  end
  local icon, icon_hl
  if ft == 'oil' then
    icon, icon_hl = MiniIcons.get('default', 'directory')
  elseif bt == '' and vim.api.nvim_buf_get_name(0) ~= '' then
    icon, icon_hl = MiniIcons.get('file', vim.api.nvim_buf_get_name(0))
  else
    icon, icon_hl = MiniIcons.get('filetype', ft ~= '' and ft or bt)
  end
  local flags = ''
  if vim.bo.modified and bt ~= 'terminal' then flags = flags .. color('DiagnosticWarn', ' ●') end
  if vim.bo.readonly and bt == '' then flags = flags .. color('DiagnosticError', ' \u{f023}') end
  return color(icon_hl, icon) .. ' %<' .. name .. flags
end

local function stl_search()
  if vim.v.hlsearch == 0 then return '' end
  local ok, count = pcall(vim.fn.searchcount, { maxcount = 999, timeout = 20 })
  if not ok or (count.total or 0) == 0 then return '' end
  local total = count.incomplete == 0 and count.total or (count.total .. '+')
  return color('Constant', ('\u{f002} %d/%s'):format(count.current, total))
end

local function stl_lsp()
  local names = vim.tbl_map(function(client) return client.name end, vim.lsp.get_clients({ bufnr = 0 }))
  return #names > 0 and color('Comment', esc(table.concat(names, ' '))) or ''
end

function _G.get_statusline()
  local wide = vim.o.columns >= 80
  local mode = stl_modes[vim.api.nvim_get_mode().mode:sub(1, 1)] or stl_modes.n
  local ok, host = pcall(function() return require('vim._core.util').remote_host() end) -- set over SSH
  local function join(parts)
    return table.concat(vim.tbl_filter(function(part) return part ~= '' end, parts), '  ')
  end
  return ('%%#%s# %s %%* '):format(mode[2], mode[1]) .. join({
    ok and host ~= '' and color('DiagnosticWarn', '@' .. esc(host)) or '',
    stl_git(wide),
    stl_file(),
  }) .. '%=' .. join({
    stl_search(),
    vim.bo.busy > 0 and '◐' or '',
    esc(vim.ui.progress_status()), -- e.g. LSP indexing
    vim.diagnostic.status(),
    wide and stl_lsp() or '',
    '%l:%c',
    '%P',
  }) .. ' '
end

vim.api.nvim_create_autocmd({ 'ModeChanged', 'LspAttach', 'LspDetach' }, {
  group = group,
  desc = 'Refresh the status line',
  callback = vim.schedule_wrap(function() vim.cmd.redrawstatus() end),
})
vim.api.nvim_create_autocmd('User', {
  group = group,
  pattern = 'GitSignsUpdate',
  desc = 'Refresh the status line when git changes load',
  callback = function() vim.cmd.redrawstatus() end,
})
