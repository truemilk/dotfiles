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

require('statusline')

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

require('lsp')
