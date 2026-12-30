vim.loader.enable()

vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

local map = vim.keymap.set
local group = vim.api.nvim_create_augroup('user-config', { clear = true })

vim.o.number = true -- hybrid line numbers: real number on the cursor line,
vim.o.relativenumber = true -- distance on every other line
vim.o.signcolumn = 'yes' -- always show the gutter so text doesn't shift
vim.o.cursorline = true
vim.o.scrolloff = 8 -- keep 8 lines visible above/below the cursor
vim.o.scrolloffpad = 1 -- ...and keep the cursor centered at the end of the file
vim.o.wrap = false
vim.o.winborder = 'rounded' -- border for floating windows (hover, diagnostics)
vim.o.list = true
vim.o.listchars = { tab = '» ', trail = '·', nbsp = '␣' }
vim.o.expandtab = true -- 4-space indent by default; filetype plugins
vim.o.shiftwidth = 4 -- may override (Go uses tabs, Terraform 2 spaces)
vim.o.tabstop = 4
vim.o.softtabstop = 4
vim.o.clipboard = 'unnamedplus' -- yank/paste use the macOS clipboard
vim.o.ignorecase = true -- case-insensitive search...
vim.o.smartcase = true -- ...unless the pattern has a capital letter
vim.o.undofile = true -- keep undo history after closing a file
vim.o.swapfile = false
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.switchbuf = 'useopen,uselast' -- jumps (incl. LSP gd) reuse a window already showing the file
vim.o.confirm = true -- ask to save instead of failing on :q
vim.o.updatetime = 250
vim.o.inccommand = 'split' -- live preview of :substitute
vim.o.foldlevelstart = 99 -- open files unfolded (folds come from Treesitter)

map('n', '<Esc>',
  '<Cmd>nohlsearch|call nvim_buf_clear_namespace(0, nvim_create_namespace("nvim.multicursor"), 0, -1)|redrawstatus<CR><Esc>',
  { desc = 'Clear search highlight and multicursors' })
map('n', '<leader>w', '<cmd>write<cr>', { desc = 'Save' })
map('n', '<leader>r', '<cmd>restart<cr>', { desc = 'Restart' })
map('n', '<leader>u', vim.pack.update, { desc = 'Update plugins' })
map('n', '<leader>q', '<cmd>quitall<cr>', { desc = 'Quit' }) -- 'confirm' asks about unsaved changes
map('x', 'J', ":move '>+1<cr>gv=gv", { silent = true, desc = 'Move selection down' })
map('x', 'K', ":move '<-2<cr>gv=gv", { silent = true, desc = 'Move selection up' })
map('n', '<C-d>', '<C-d>zz', { desc = 'Half page down' })
map('n', '<C-u>', '<C-u>zz', { desc = 'Half page up' })
map('n', 'n', 'nzzzv', { desc = 'Next match' })
map('n', 'N', 'Nzzzv', { desc = 'Previous match' })

vim.api.nvim_create_autocmd({ 'TextYankPost', 'TextPutPost' }, {
  group = group,
  desc = 'Briefly highlight yanked and pasted text',
  callback = function() vim.hl.hl_op() end,
})

vim.api.nvim_create_autocmd('FileType', {
  group = group,
  pattern = 'terraform-vars',
  callback = function()
    vim.bo.shiftwidth = 2
    vim.bo.tabstop = 2
    vim.bo.softtabstop = 2
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  group = group,
  pattern = { 'markdown', 'text' },
  callback = function(ev)
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
    vim.opt_local.breakindent = true
    vim.opt_local.number = false
    vim.opt_local.relativenumber = false
  end,
})

vim.api.nvim_create_autocmd('PackChanged', {
  group = group,
  callback = function(ev)
    if ev.data.spec.name == 'nvim-treesitter' and ev.data.kind == 'update' then
      if not ev.data.active then vim.cmd.packadd('nvim-treesitter') end
      vim.cmd('TSUpdate')
    end
  end,
})

local function gh(repo) return 'https://github.com/' .. repo end

vim.pack.add({
  gh('stevearc/oil.nvim'),
  gh('nvim-mini/mini.icons'),
  gh('EdenEast/nightfox.nvim'),
  gh('ibhagwan/fzf-lua'),
  { src = gh('nvim-treesitter/nvim-treesitter'), version = 'main' },
  gh('lewis6991/gitsigns.nvim'),
  gh('folke/which-key.nvim'),
  gh('folke/flash.nvim'),
  gh('neovim/nvim-lspconfig'),
  gh('meanderingprogrammer/render-markdown.nvim'),
})

vim.cmd.colorscheme('carbonfox')

require('mini.icons').setup()

-- Status line: mode, git and file on the left; search, diagnostics, LSP and position on the right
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

function _G.get_oil_winbar()
  local bufnr = vim.api.nvim_win_get_buf(vim.g.statusline_winid)
  local dir = require('oil').get_current_dir(bufnr)
  return dir and vim.fn.fnamemodify(dir, ':~') or vim.api.nvim_buf_get_name(0)
end

local oil_detail = false
local oil = require('oil')
oil.setup({
  default_file_explorer = true, -- `nvim .` opens Oil
  delete_to_trash = true,
  skip_confirm_for_simple_edits = true,
  watch_for_changes = true,
  win_options = {
    winbar = '%!v:lua.get_oil_winbar()',
  },
  view_options = {
    show_hidden = true,
    is_always_hidden = function(name) return name == '.git' end,
  },
  keymaps = {
    ['<BS>'] = { 'actions.parent', mode = 'n' },
    ['-'] = false, -- give - back its normal Vim meaning
    ['gd'] = {
      desc = 'Toggle file details',
      callback = function()
        oil_detail = not oil_detail
        if oil_detail then
          oil.set_columns({ 'icon', 'permissions', 'size', 'mtime' })
        else
          oil.set_columns({ 'icon' })
        end
      end,
    },
  },
  float = {
    padding = 2,
    max_width = 0.8,
    max_height = 0.8,
    preview_split = 'right',
  },
})
map('n', '<leader>o', '<cmd>Oil --float<cr>', { desc = 'Open file explorer' })

local fzf = require('fzf-lua')
fzf.setup()
fzf.register_ui_select() -- use fzf-lua for pickers like LSP code actions
map('n', '<leader>sf', fzf.files, { desc = 'Search files' })
map('n', '<leader>sg', fzf.live_grep, { desc = 'Search by grep' })
map('n', '<leader>sw', fzf.grep_cword, { desc = 'Search word under cursor' })
map('n', '<leader>sh', fzf.helptags, { desc = 'Search help' })
map('n', '<leader>sd', fzf.diagnostics_workspace, { desc = 'Search diagnostics' })
map('n', '<leader>sr', fzf.resume, { desc = 'Resume last search' })
map('n', '<leader>s.', fzf.oldfiles, { desc = 'Search recent files' })
map('n', '<leader>sk', fzf.keymaps, { desc = 'Search keymaps' })
map('n', '<leader>ss', fzf.lsp_document_symbols, { desc = 'Search document symbols' })
map('n', '<leader>sS', fzf.lsp_live_workspace_symbols, { desc = 'Search workspace symbols' })
map('n', '<leader>/', fzf.blines, { desc = 'Search current buffer' })
map('n', '<leader><leader>', fzf.buffers, { desc = 'Open buffers' })

local flash = require('flash')
flash.setup()
map({ 'n', 'x', 'o' }, 's', function()
  flash.jump({ search = { mode = function(str) return '\\<' .. str end } })
end, { desc = 'Jump to word' })

require('nvim-treesitter').install({
  'bash', 'go', 'gomod', 'gosum', 'gowork', 'hcl', 'json', 'lua', 'luadoc',
  'markdown', 'markdown_inline', 'python', 'query', 'rust', 'terraform', 'toml',
  'vim', 'vimdoc', 'yaml',
})
vim.api.nvim_create_autocmd('FileType', {
  group = group,
  desc = 'Start Treesitter when a parser is available',
  callback = function(ev)
    local lang = vim.treesitter.language.get_lang(ev.match)
    if not lang or not pcall(vim.treesitter.start, ev.buf, lang) then return end
    if vim.treesitter.query.get(lang, 'indents') then
      vim.bo[ev.buf].indentexpr = require('nvim-treesitter').indentexpr
    end
    if vim.api.nvim_get_current_buf() == ev.buf then
      vim.wo[0][0].foldmethod = 'expr'
      vim.wo[0][0].foldexpr = 'v:lua.vim.treesitter.foldexpr()'
    end
  end,
})

require('render-markdown').setup({})

require('gitsigns').setup({
  on_attach = function(buf)
    local gs = require('gitsigns')
    local function bmap(mode, lhs, rhs, desc) map(mode, lhs, rhs, { buffer = buf, desc = desc }) end
    local function selection() return { vim.fn.line('.'), vim.fn.line('v') } end
    bmap('n', ']c', function()
      if vim.wo.diff then vim.cmd.normal({ ']c', bang = true }) else gs.nav_hunk('next') end
    end, 'Next git hunk')
    bmap('n', '[c', function()
      if vim.wo.diff then vim.cmd.normal({ '[c', bang = true }) else gs.nav_hunk('prev') end
    end, 'Previous git hunk')
    bmap('n', '<leader>hp', gs.preview_hunk, 'Preview hunk')
    bmap('n', '<leader>hs', gs.stage_hunk, 'Stage/unstage hunk') -- on a staged hunk, unstages it
    bmap('n', '<leader>hr', gs.reset_hunk, 'Reset hunk')
    bmap('x', '<leader>hs', function() gs.stage_hunk(selection()) end, 'Stage selected lines')
    bmap('x', '<leader>hr', function() gs.reset_hunk(selection()) end, 'Reset selected lines')
    bmap('n', '<leader>hS', gs.stage_buffer, 'Stage buffer')
    bmap('n', '<leader>hd', gs.diffthis, 'Diff against index')
    bmap('n', '<leader>hb', gs.blame_line, 'Blame line')
    bmap({ 'o', 'x' }, 'ih', gs.select_hunk, 'Git hunk') -- e.g. dih, yih, vih
  end,
})

local wk = require('which-key')
wk.setup()
wk.add({
  { '<leader>s', group = 'search' },
  { '<leader>h', group = 'git hunk', mode = { 'n', 'x' } },
  { 'gr', group = 'LSP', mode = { 'n', 'x' } }, -- Neovim's built-in grn, gra, grr, gri, grt
  { '<leader><leader>', desc = 'Open buffers' },
  { '<leader>/', desc = 'Search current buffer' },
  { '<leader>f', desc = 'Format buffer' },
  { '<leader>o', desc = 'Open file explorer' },
  { '<leader>q', desc = 'Quit' },
  { '<leader>w', desc = 'Save' },
  { '<leader>r', desc = 'Restart' },
  { '<leader>u', desc = 'Update plugins' },
})

vim.lsp.config('lua_ls', {
  on_init = function(client)
    local root = client.workspace_folders and client.workspace_folders[1].name
    if root and root ~= vim.fn.stdpath('config')
        and (vim.uv.fs_stat(root .. '/.luarc.json') or vim.uv.fs_stat(root .. '/.luarc.jsonc')) then
      return
    end
    client.config.settings.Lua = vim.tbl_deep_extend('force', client.config.settings.Lua, {
      runtime = { version = 'LuaJIT', path = { 'lua/?.lua', 'lua/?/init.lua' } },
      workspace = { checkThirdParty = false, library = { vim.env.VIMRUNTIME } },
    })
  end,
  settings = { Lua = {} },
})

vim.lsp.enable({ 'lua_ls', 'gopls', 'rust_analyzer', 'terraformls', 'ty', 'ruff' })

vim.diagnostic.config({
  virtual_text = { current_line = true }, -- message at the end of the cursor line only
  severity_sort = true, -- errors before warnings
  float = { source = 'if_many' },
})

vim.o.completeopt = { 'menuone', 'noselect', 'popup', 'fuzzy' }

map('n', '<leader>f', function() vim.lsp.buf.format({ async = true }) end, { desc = 'Format buffer' })

vim.api.nvim_create_autocmd('LspAttach', {
  group = group,
  callback = function(ev)
    local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
    map('n', 'gd', vim.lsp.buf.definition, { buffer = ev.buf, desc = 'Go to definition' })
    if client.root_dir then vim.cmd.bcd(client.root_dir) end
    if client:supports_method('textDocument/completion') then
      local provider = client.server_capabilities.completionProvider
      local chars = provider.triggerCharacters or {}
      local seen = {}
      for _, c in ipairs(chars) do seen[c] = true end
      for c in ('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_'):gmatch('.') do
        if not seen[c] then table.insert(chars, c) end
      end
      provider.triggerCharacters = chars
      vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
      map('i', '<C-Space>', vim.lsp.completion.get, { buffer = ev.buf, desc = 'Trigger completion' })
    end
  end,
})
