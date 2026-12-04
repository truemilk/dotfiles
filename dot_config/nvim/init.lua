-- init.lua: a basic single-file config for Neovim 0.12+
--
-- Plugins use Neovim's built-in manager, vim.pack:
--   :lua vim.pack.update()   check for updates (review, then :write to apply)
-- Installed plugin versions are recorded in nvim-pack-lock.json next to this
-- file. Commit it if you keep your config in git.
--
-- Language servers are NOT installed by this config. Keep these on your PATH:
--   lua-language-server, gopls, rust-analyzer, terraform-ls

-- Leader keys must be set before any mapping that uses them.
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

local map = vim.keymap.set
local group = vim.api.nvim_create_augroup('user-config', { clear = true })

--------------------------------------------------------------------------------
-- Options
--------------------------------------------------------------------------------

-- UI
vim.o.number = true -- hybrid line numbers: real number on the cursor line,
vim.o.relativenumber = true -- distance on every other line
vim.o.signcolumn = 'yes' -- always show the gutter so text doesn't shift
vim.o.cursorline = true
vim.o.scrolloff = 8 -- keep 8 lines visible above/below the cursor
vim.o.wrap = false
vim.o.winborder = 'rounded' -- border for floating windows (hover, diagnostics)
vim.o.list = true
vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }

-- Editing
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
vim.o.confirm = true -- ask to save instead of failing on :q
vim.o.updatetime = 250
vim.o.inccommand = 'split' -- live preview of :substitute

--------------------------------------------------------------------------------
-- Keymaps
--------------------------------------------------------------------------------

map('n', '<Esc>', '<cmd>nohlsearch<cr>', { desc = 'Clear search highlight' })
map('n', '<leader>w', '<cmd>write<cr>', { desc = 'Save file' })

-- Move between windows
map('n', '<C-h>', '<C-w>h', { desc = 'Window left' })
map('n', '<C-j>', '<C-w>j', { desc = 'Window down' })
map('n', '<C-k>', '<C-w>k', { desc = 'Window up' })
map('n', '<C-l>', '<C-w>l', { desc = 'Window right' })

-- Move selected lines down/up and re-indent them
map('x', 'J', ":move '>+1<cr>gv=gv", { silent = true, desc = 'Move selection down' })
map('x', 'K', ":move '<-2<cr>gv=gv", { silent = true, desc = 'Move selection up' })

-- Keep the cursor centered after big jumps and search jumps
map('n', '<C-d>', '<C-d>zz', { desc = 'Half page down' })
map('n', '<C-u>', '<C-u>zz', { desc = 'Half page up' })
map('n', 'n', 'nzzzv', { desc = 'Next match' })
map('n', 'N', 'Nzzzv', { desc = 'Previous match' })

--------------------------------------------------------------------------------
-- Autocommands
--------------------------------------------------------------------------------

vim.api.nvim_create_autocmd('TextYankPost', {
  group = group,
  desc = 'Briefly highlight yanked text',
  callback = function() vim.hl.on_yank() end,
})

-- .tf files get 2-space indent from Neovim's terraform filetype plugin;
-- .tfvars files have no filetype plugin, so match `terraform fmt` here.
vim.api.nvim_create_autocmd('FileType', {
  group = group,
  pattern = 'terraform-vars',
  callback = function()
    vim.bo.shiftwidth = 2
    vim.bo.tabstop = 2
    vim.bo.softtabstop = 2
  end,
})

--------------------------------------------------------------------------------
-- Plugins
--------------------------------------------------------------------------------

-- Rebuild Treesitter parsers when nvim-treesitter is updated.
-- This must be defined before vim.pack.add().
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

-- On first start this asks for confirmation, then clones everything.
vim.pack.add({
  gh('EdenEast/nightfox.nvim'), -- colorschemes, including carbonfox
  gh('nvim-mini/mini.icons'),
  gh('stevearc/oil.nvim'),
  gh('ibhagwan/fzf-lua'),
  { src = gh('nvim-treesitter/nvim-treesitter'), version = 'main' },
  gh('lewis6991/gitsigns.nvim'),
  gh('folke/which-key.nvim'),
  gh('neovim/nvim-lspconfig'), -- server definitions only (cmd, filetypes, root)
})

-- Colorscheme
vim.cmd.colorscheme('carbonfox')

-- Icons (requires a Nerd Font in your terminal)
require('mini.icons').setup()

-- File explorer: edit directories like buffers. Save with :w to apply changes.
require('oil').setup({
  keymaps = {
    -- Let <C-h>/<C-l> move between windows here too (split with <C-s> instead)
    ['<C-h>'] = false,
    ['<C-l>'] = false,
  },
})
map('n', '-', '<cmd>Oil<cr>', { desc = 'Open parent directory' })

-- Fuzzy finder
local fzf = require('fzf-lua')
fzf.setup()
fzf.register_ui_select() -- use fzf-lua for pickers like LSP code actions
map('n', '<leader>sf', fzf.files, { desc = 'Search files' })
map('n', '<leader>sg', fzf.live_grep, { desc = 'Search by grep' })
map('n', '<leader>sw', fzf.grep_cword, { desc = 'Search word under cursor' })
map('n', '<leader>sh', fzf.helptags, { desc = 'Search help' })
map('n', '<leader>sd', fzf.diagnostics_workspace, { desc = 'Search diagnostics' })
map('n', '<leader>sr', fzf.resume, { desc = 'Resume last search' })
map('n', '<leader><leader>', fzf.buffers, { desc = 'Open buffers' })

-- Treesitter: install parsers (compiled in the background, already-installed
-- ones are skipped), then use them for highlighting and indentation.
require('nvim-treesitter').install({
  'bash', 'go', 'gomod', 'gosum', 'gowork', 'hcl', 'json', 'lua', 'luadoc',
  'markdown', 'markdown_inline', 'query', 'rust', 'terraform', 'toml', 'vim',
  'vimdoc', 'yaml',
})
vim.api.nvim_create_autocmd('FileType', {
  group = group,
  desc = 'Start Treesitter when a parser is available',
  callback = function(ev)
    local lang = vim.treesitter.language.get_lang(ev.match)
    if not lang or not pcall(vim.treesitter.start, ev.buf, lang) then return end
    if vim.treesitter.query.get(lang, 'indents') then
      vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

-- Git signs in the gutter, plus hunk actions
require('gitsigns').setup({
  on_attach = function(buf)
    local gs = require('gitsigns')
    local function bmap(lhs, rhs, desc) map('n', lhs, rhs, { buffer = buf, desc = desc }) end
    bmap(']c', function()
      if vim.wo.diff then vim.cmd.normal({ ']c', bang = true }) else gs.nav_hunk('next') end
    end, 'Next git hunk')
    bmap('[c', function()
      if vim.wo.diff then vim.cmd.normal({ '[c', bang = true }) else gs.nav_hunk('prev') end
    end, 'Previous git hunk')
    bmap('<leader>hp', gs.preview_hunk, 'Preview hunk')
    bmap('<leader>hs', gs.stage_hunk, 'Stage hunk')
    bmap('<leader>hr', gs.reset_hunk, 'Reset hunk')
    bmap('<leader>hb', gs.blame_line, 'Blame line')
  end,
})

-- Popup listing the keys that can follow <leader> (and other prefixes)
local wk = require('which-key')
wk.setup()
wk.add({
  { '<leader>s', group = 'search' },
  { '<leader>h', group = 'git hunk' },
})

--------------------------------------------------------------------------------
-- LSP
--------------------------------------------------------------------------------

-- Teach lua_ls about the Neovim API (so `vim` isn't an undefined global).
-- Note: this applies to every Lua project, not just this config.
vim.lsp.config('lua_ls', {
  settings = {
    Lua = {
      runtime = { version = 'LuaJIT' },
      workspace = { checkThirdParty = false, library = { vim.env.VIMRUNTIME } },
    },
  },
})

vim.lsp.enable({ 'lua_ls', 'gopls', 'rust_analyzer', 'terraformls' })

vim.diagnostic.config({
  virtual_text = true, -- message at the end of the line
  severity_sort = true, -- errors before warnings
  float = { source = 'if_many' },
})

-- Completion popup: <C-n>/<C-p> to move, <C-y> to accept, <C-e> to dismiss.
vim.opt.completeopt = { 'menuone', 'noselect', 'popup', 'fuzzy' }

-- Neovim already maps (when a server is attached):
--   K hover · grn rename · gra code action · grr references · gri implementation
--   grt type definition · gO document symbols · <C-s> signature help (insert)
--   [d ]d previous/next diagnostic · <C-w>d diagnostic under cursor
map('n', '<leader>f', function() vim.lsp.buf.format({ async = true }) end, { desc = 'Format buffer' })

vim.api.nvim_create_autocmd('LspAttach', {
  group = group,
  callback = function(ev)
    local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
    map('n', 'gd', vim.lsp.buf.definition, { buffer = ev.buf, desc = 'Go to definition' })

    if client:supports_method('textDocument/completion') then
      -- Built-in autotrigger only fires on the server's trigger characters
      -- (like "."). Add word characters so the popup opens as you type.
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
