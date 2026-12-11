-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  -- THEMES
  { "sainnhe/sonokai" },

  -- Filetypes
  { "darfink/vim-plist" },

  -- Tags
  { "ludovicchabant/vim-gutentags" },
  { "majutsushi/tagbar" },

  -- Fuzzy finder
  { "junegunn/fzf", dir = "~/.fzf", build = "./install --all" },
  { "junegunn/fzf.vim" },

  -- Git
  { "tpope/vim-fugitive" },
  { "junegunn/gv.vim" },
  { "sindrets/diffview.nvim" },

  -- Statusline
  {
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
  },

  -- Treesitter
  {
    "nvim-treesitter/nvim-treesitter",
    build = ":TSUpdate",
    config = function()
      -- Neovim bundles the Lua, Vim and Vimdoc parsers.
      require("nvim-treesitter").install({ "rust", "python" })
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(args)
          if not pcall(vim.treesitter.start, args.buf) then return end
          local lang = vim.treesitter.get_parser(args.buf):lang()
          if vim.treesitter.query.get(lang, "indents") then
            vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })
    end,
  },

  -- Keybinding help
  { "liuchengxu/vim-which-key" },

  -- Buffer management
  { "Asheq/close-buffers.vim" },
  { "stefandtw/quickfix-reflector.vim" },

  -- Linting and formatting
  { "mfussenegger/nvim-lint" },
  {
    "stevearc/conform.nvim",
    config = function()
      require("conform").setup({
        formatters_by_ft = {
          python = { "black" },
          hcl = { "hclfmt" },
          javascript = { "deno_fmt" },
          typescript = { "deno_fmt" },
          typescriptreact = { "deno_fmt" },
          rust = { "rustfmt" },
        },

        formatters = {
          hclfmt = {
            command = "hclfmt",
            stdin = true,
          },
        },
      })
    end,
  },

  -- LSP and completion
  { "neovim/nvim-lspconfig" },
  { "hrsh7th/cmp-nvim-lsp" },
  { "hrsh7th/cmp-buffer" },
  { "hrsh7th/cmp-path" },
  { "hrsh7th/cmp-cmdline" },
  { "hrsh7th/nvim-cmp" },

  -- LSP progress
  { "j-hui/fidget.nvim" },

  -- Terraform
  { "hashivim/vim-terraform", ft = "terraform" },

  -- Text manipulation
  {
    "farfanoide/inflector.vim",
    init = function()
      vim.g.inflector_mapping = "gI"
    end,
  },

  -- Color preview
  {
    "rrethy/vim-hexokinase",
    build = "make hexokinase",
    init = function()
      vim.g.Hexokinase_ftEnabled = { "less" }
      vim.g.Hexokinase_highlighters = { "backgroundfull" }
    end,
  },
})
