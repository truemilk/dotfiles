-- Language servers, diagnostics and completion
local map = vim.keymap.set
local group = vim.api.nvim_create_augroup('user-lsp', { clear = true })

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
