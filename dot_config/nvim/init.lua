-- init.lua: a basic single-file config for Neovim 0.13+
--
-- Plugins use Neovim's built-in manager, vim.pack:
--   :packupdate        check for updates (review, then :write to apply)
--   :packdel {name}    delete a plugin after removing it from vim.pack.add()
-- Installed plugin versions are recorded in nvim-pack-lock.json next to this
-- file. Commit it if you keep your config in git.
--
-- Language servers are NOT installed by this config. Keep these on your PATH:
--   lua-language-server, gopls, rust-analyzer, terraform-ls, ty, ruff

-- Cache compiled Lua modules for faster startup. Keep this before any require().
vim.loader.enable()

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
vim.o.scrolloffpad = 1 -- ...and keep the cursor centered at the end of the file
vim.o.wrap = false
vim.o.winborder = 'rounded' -- border for floating windows (hover, diagnostics)
vim.o.list = true
vim.o.listchars = { tab = '» ', trail = '·', nbsp = '␣' }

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
vim.o.switchbuf = 'useopen,uselast' -- jumps (incl. LSP gd) reuse a window already showing the file
vim.o.confirm = true -- ask to save instead of failing on :q
vim.o.updatetime = 250
vim.o.inccommand = 'split' -- live preview of :substitute
vim.o.foldlevelstart = 99 -- open files unfolded (folds come from Treesitter)

--------------------------------------------------------------------------------
-- Keymaps
--------------------------------------------------------------------------------

-- <Esc> also clears multicursors (placed with Q), like the default <C-l>.
-- The trailing <Esc> passes a real Esc on, so plugins watching for it
-- (flash clears its f/t highlights) still see one.
map('n', '<Esc>',
  '<Cmd>nohlsearch|call nvim_buf_clear_namespace(0, nvim_create_namespace("nvim.multicursor"), 0, -1)<CR><Esc>',
  { desc = 'Clear search highlight and multicursors' })
map('n', '<leader>w', '<cmd>write<cr>', { desc = 'Save' })
map('n', '<leader>r', '<cmd>restart<cr>', { desc = 'Restart' })
map('n', '<leader>q', '<cmd>quitall<cr>', { desc = 'Quit' }) -- 'confirm' asks about unsaved changes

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

vim.api.nvim_create_autocmd({ 'TextYankPost', 'TextPutPost' }, {
  group = group,
  desc = 'Briefly highlight yanked and pasted text',
  callback = function() vim.hl.hl_op() end,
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
  gh('nvim-mini/mini.icons'),
  gh('stevearc/oil.nvim'),
  gh('ibhagwan/fzf-lua'),
  { src = gh('nvim-treesitter/nvim-treesitter'), version = 'main' },
  gh('lewis6991/gitsigns.nvim'),
  gh('folke/which-key.nvim'),
  gh('folke/flash.nvim'),
  gh('neovim/nvim-lspconfig'), -- server definitions only (cmd, filetypes, root)
})

-- Icons (requires a Nerd Font in your terminal)
require('mini.icons').setup()

-- File explorer: edit directories like buffers. Save with :w to apply changes.
-- Inside Oil: <CR> open, <BS> up a directory, <C-c> close, g? all keys.
require('oil').setup({
  keymaps = {
    ['<BS>'] = { 'actions.parent', mode = 'n' },
    ['-'] = false, -- give - back its normal Vim meaning
  },
})
map('n', '<leader>o', '<cmd>Oil<cr>', { desc = 'Open file explorer' })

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
map('n', '<leader>s.', fzf.oldfiles, { desc = 'Search recent files' })
map('n', '<leader>sk', fzf.keymaps, { desc = 'Search keymaps' })
map('n', '<leader>ss', fzf.lsp_document_symbols, { desc = 'Search document symbols' })
map('n', '<leader>sS', fzf.lsp_live_workspace_symbols, { desc = 'Search workspace symbols' })
map('n', '<leader>/', fzf.blines, { desc = 'Search current buffer' })
map('n', '<leader><leader>', fzf.buffers, { desc = 'Open buffers' })

-- Jump: s, then the first letter of a word, then the label shown on it.
-- Also works after an operator: d then s deletes up to the word you pick.
-- Flash also extends f/t/F/T: they search past the current line.
local flash = require('flash')
flash.setup()
map({ 'n', 'x', 'o' }, 's', function()
  flash.jump({ search = { mode = function(str) return '\\<' .. str end } })
end, { desc = 'Jump to word' })

-- Treesitter: install parsers (compiled in the background, already-installed
-- ones are skipped), then use them for highlighting, indentation and folds.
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
    -- Fold options are window-local. Skip buffers loaded in the background
    -- (e.g. fzf previews) so the options don't land on the wrong window.
    if vim.api.nvim_get_current_buf() == ev.buf then
      vim.wo[0][0].foldmethod = 'expr'
      vim.wo[0][0].foldexpr = 'v:lua.vim.treesitter.foldexpr()'
    end
  end,
})

-- Git signs in the gutter, plus hunk actions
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

-- Popup listing the keys that can follow <leader> (and other prefixes)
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
})

--------------------------------------------------------------------------------
-- LSP
--------------------------------------------------------------------------------

-- Teach lua_ls about the Neovim API (so `vim` isn't an undefined global).
-- Skipped for other projects that have their own .luarc.json(c), so their
-- settings win. Pattern from nvim-lspconfig's lsp/lua_ls.lua.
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

-- Python: ty (types, completion, navigation; picks up the project's .venv)
-- plus ruff (linting, formatting, organize imports via code action).
vim.lsp.enable({ 'lua_ls', 'gopls', 'rust_analyzer', 'terraformls', 'ty', 'ruff' })

vim.diagnostic.config({
  virtual_text = { current_line = true }, -- message at the end of the cursor line only
  severity_sort = true, -- errors before warnings
  float = { source = 'if_many' },
})

-- Completion popup: <C-n>/<C-p> to move, <C-y> to accept, <C-e> to dismiss.
vim.o.completeopt = { 'menuone', 'noselect', 'popup', 'fuzzy' }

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

    -- Use the project root as this buffer's working directory (only while
    -- it's focused), so fzf, :! and :terminal run from the project root.
    if client.root_dir then vim.cmd.bcd(client.root_dir) end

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
