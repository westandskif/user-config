local M = {}

-- Build quickfix list from selected files
local function build_quickfix_list(lines)
  local qf_list = vim.tbl_map(function(line)
    return { filename = line }
  end, lines)
  vim.fn.setqflist(qf_list)
  vim.cmd('copen')
end

function M.setup()
  -- FZF actions
  vim.g.fzf_action = {
    ['ctrl-q'] = build_quickfix_list,
    ['ctrl-t'] = 'tab split',
    ['ctrl-x'] = 'split',
    ['ctrl-v'] = 'vsplit',
  }

  -- FZF default options
  vim.env.FZF_DEFAULT_OPTS = '--bind ctrl-a:select-all,ctrl-f:preview-page-down,ctrl-b:preview-page-up --ansi'
  vim.env.FZF_DEFAULT_COMMAND = 'fd --type f --hidden'

  -- FZF preview window
  vim.g.fzf_preview_window = { 'right,50%', '?' }

  -- Set tags from TAG_DIRS environment variable
  local function set_tags()
    local raw = vim.env.TAG_DIRS
    if not raw or raw == "" then
      return
    end
    for path in vim.gsplit(raw, "[:\n]", { trimempty = true }) do
      local tag_file = path .. "/tags"
      if not vim.list_contains(vim.opt.tags:get(), tag_file) then
        vim.opt.tags:append(tag_file)
      end
    end
  end

  -- Call set_tags on VimEnter
  vim.api.nvim_create_autocmd('VimEnter', {
    callback = set_tags,
    once = true,
  })
end

-- Auto-setup when module is loaded
M.setup()

return M
