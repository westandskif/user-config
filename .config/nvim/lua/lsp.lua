vim.opt.completeopt = { "menuone", "noselect" }
vim.diagnostic.config({
  underline = false,
  virtual_text = true,
  severity_sort = true,
})

local cmp = require'cmp'

-- https://github.com/neovim/nvim-lspconfig/tree/master/lua/lspconfig/configs
cmp.setup({
  completion = {
      autocomplete = false
  },
  window = {
    -- completion = cmp.config.window.bordered(),
    -- documentation = cmp.config.window.bordered(),
  },
  mapping = cmp.mapping.preset.insert({
    -- ['<C-b>'] = cmp.mapping.scroll_docs(-4),
    -- ['<C-f>'] = cmp.mapping.scroll_docs(4),
    -- ['<C-Space>'] = cmp.mapping.complete(),
    ['<esc>'] = cmp.mapping(function()
      if cmp.visible() then
        local key = vim.api.nvim_replace_termcodes("<c-e>", true, false, true)
        vim.api.nvim_feedkeys(key, 'n', false)
        cmp.abort()
      else
        cmp.complete()
      end
    end),
    ['<Tab>'] = cmp.mapping(function()
      if cmp.visible() then
        cmp.select_next_item({behavior = 'insert'})
      else
        local key = vim.api.nvim_replace_termcodes("<c-n>", true, false, true)
        vim.api.nvim_feedkeys(key, 'n', false)

        -- vim.cmd("normal gv=gv")
      end
    end),
    -- ['<C-e>'] = cmp.mapping.abort(),
    ['<CR>'] = cmp.mapping.confirm({ select = true }), -- Accept currently selected item. Set `select` to `false` to only confirm explicitly selected items.
  }),
  sources = cmp.config.sources({
    { name = 'nvim_lsp' },
    -- { name = 'vsnip' }, -- For vsnip users.
    -- { name = 'luasnip' }, -- For luasnip users.
    -- { name = 'ultisnips' }, -- For ultisnips users.
    -- { name = 'snippy' }, -- For snippy users.
  })
})

-- Use buffer source for `/` and `?` (if you enabled `native_menu`, this won't work anymore).
cmp.setup.cmdline({ '/', '?' }, {
  mapping = cmp.mapping.preset.cmdline(),
  sources = {
    { name = 'buffer' }
  }
})

-- Use cmdline & path source for ':' (if you enabled `native_menu`, this won't work anymore).
cmp.setup.cmdline(':', {
  mapping = cmp.mapping.preset.cmdline(),
  sources = cmp.config.sources({
    { name = 'path' }
  }, {
    { name = 'cmdline' }
  }),
  matching = { disallow_symbol_nonprefix_matching = false }
})

-- Set up lspconfig.
local capabilities = require('cmp_nvim_lsp').default_capabilities()
capabilities.textDocument.completion.completionItem.snippetSupport = true

local on_init = function(client, initialization_result)
  if client.server_capabilities then
    client.server_capabilities.documentFormattingProvider = false
    client.server_capabilities.semanticTokensProvider = false  -- turn off semantic tokens
  end
end

local function on_attach(_, bufnr)
  local opts = { buffer = bufnr, silent = true }
  vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)
  vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)
  vim.keymap.set("n", "gi", vim.lsp.buf.implementation, opts)
  vim.keymap.set("n", "<C-k>", vim.lsp.buf.signature_help, opts)
  vim.keymap.set("n", "<leader>rn", "<cmd>lua vim.lsp.buf.rename()<CR>", opts)
end

-- PYTHON
-- NVIM_PY_LSP=zuban nvim ... to try zuban instead of pylsp
if vim.env.NVIM_PY_LSP == 'zuban' then
    vim.lsp.config('zuban', { on_init = on_init, on_attach = on_attach })
    vim.lsp.enable('zuban')
else
    -- available settings at https://github.com/python-lsp/python-lsp-server/blob/develop/pylsp/config/schema.json
    vim.lsp.config('pylsp', {
        on_init = on_init,
        on_attach = on_attach,
        settings = {
            pylsp = {
                plugins = {
                    pycodestyle = { enabled = false },
                    pylint = { enabled = false },
                    yapf = { enabled = false },
                    pyflakes = { enabled = false },
                    mccabe = { enabled = false },
                }
            }
        }
    })
    vim.lsp.enable('pylsp')
end

-- RUST
vim.lsp.config('rust_analyzer', {
    on_attach = on_attach,
    capabilities = capabilities,
})
vim.lsp.enable('rust_analyzer')

-- TS
-- vim.lsp.config('ts_ls', {
--     -- cmd = {"/home/nik/work/aprenita/.githooks/bin/typescript-language-server", "--stdio"},
--     cmd = {"typescript-language-server", "--stdio"},
--     on_attach = on_attach,
-- })
-- vim.lsp.enable('ts_ls')

-- DENO
vim.lsp.config('denols', {
    on_attach = on_attach,
    capabilities = capabilities,
})
vim.lsp.enable('denols')

-- C
vim.lsp.config('ccls', {
    on_attach = on_attach,
    capabilities = capabilities,
})
vim.lsp.enable('ccls')
