local M = {}

local function path_as_import(path, name)
  path = path:gsub("/", ".")
  path = path:gsub("%.py$", "")
  return "from " .. path .. " import " .. name
end

local function do_import(import_path)
  vim.cmd("normal! O" .. import_path)
end

function M.auto_import(name)
  -- Bypass tagfunc, use tags file directly
  local saved_tagfunc = vim.bo.tagfunc
  vim.bo.tagfunc = ""
  
  local tags = vim.fn.taglist("^" .. name .. "$")
  
  vim.bo.tagfunc = saved_tagfunc

  -- Filter top-level tags
  local filtered_tags = vim.tbl_filter(function(tag)
    local char = tag.cmd:sub(3, 3)
    return char ~= " "
  end, tags)

  local matched_files = vim.tbl_map(function(tag)
    return tag.filename
  end, filtered_tags)

  -- Strip base path from each tagfile
  local tagfiles = vim.fn.tagfiles()

  for _, tagfile in ipairs(tagfiles) do
    local base = vim.fn.fnamemodify(tagfile, ":p:h")
    matched_files = vim.tbl_map(function(file)
      return (file:gsub("^" .. vim.pesc(base) .. "/", ""))
    end, matched_files)
  end

  -- Prepare import strings
  local imports = vim.tbl_map(function(file)
    return path_as_import(file, name)
  end, matched_files)

  local size = #imports
  if size < 1 then
    vim.api.nvim_echo({ { "[AutoImport] Not found!", "WarningMsg" } }, false, {})
    return
  end

  if size == 1 then
    do_import(imports[1])
    return
  end

  vim.fn["fzf#run"](vim.fn["fzf#wrap"]({
    source = imports,
    sink = do_import,
  }))
end

function M.lint(name)
  local lint = require("lint")
  local win = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_get_current_buf()
  lint.try_lint(name)

  local poller = require("fidget.poll").Poller {
    name = "Linting",
    poll = function()
      if not vim.api.nvim_win_is_valid(win) or vim.api.nvim_win_get_buf(win) ~= buf then
        return false
      end
      if vim.list_contains(lint.get_running(buf), name) then return true end
      vim.diagnostic.setloclist({
        namespace = lint.get_namespace(name),
        winnr = win,
        open = vim.api.nvim_get_current_win() == win,
      })
      return false
    end,
  }
  poller:start_polling(25)
end

vim.g.python_pep8_indent_searchpair_timeout = 20
vim.api.nvim_create_autocmd("FileType", {
  pattern = "python",
  callback = function(args)
    vim.bo[args.buf].shiftwidth = 4
    vim.bo[args.buf].tabstop = 4
    vim.bo[args.buf].softtabstop = 4
    vim.bo[args.buf].expandtab = true

    local opts = { buffer = args.buf, silent = true }
    vim.keymap.set("n", "<localleader>lmq", "<cmd>lua require('python').lint('ruff')<CR>", opts)
    vim.keymap.set("n", "<localleader>lma", "<cmd>lua require('python').lint('mypy')<CR>", opts)
    vim.keymap.set("n", "<localleader>lai", "<cmd>lua require('python').auto_import(vim.fn.expand('<cword>'))<CR>", opts)
  end,
})

return M
