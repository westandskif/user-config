local map = vim.keymap.set
local silent = { silent = true }

map("n", "<Esc>", function() vim.fn.setreg("/", "") end, silent)
for _, lhs in ipairs({ "jk", "Jk", "jK", "JK" }) do
  map("i", lhs, "<Esc>")
end
map("t", "jk", [[<C-\><C-n>]])
map("i", "0P", "<C-r>0")
map("n", "<Up>", "Nzz")
map("n", "<Down>", "nzz")
map({ "o", "x" }, "il", ":<C-u>normal! _vg_<CR>", silent)
map("x", "P", '"0p')

for i, rhs in ipairs({ "<C-y>", "<C-e>", "<C-u>", "<C-d>", "zH", "zL" }) do
  map({ "n", "x" }, "<F" .. i .. ">", rhs)
end
map("n", "<F7>", "<cmd>normal! zszH<CR>", silent)

for _, name in ipairs({ "W", "Q", "Wq" }) do
  vim.api.nvim_create_user_command(name, name:lower(), {})
end

-- Window navigation, including netrw's buffer-local overrides.
local directions = { "h", "j", "k", "l" }
for _, dir in ipairs(directions) do
  map("n", "g" .. dir, "<C-w>" .. dir)
  map("n", "g" .. dir:upper(), "mW<C-w>" .. dir .. "`Wzz")
end
vim.api.nvim_create_autocmd("FileType", {
  pattern = "netrw",
  callback = function(args)
    for _, dir in ipairs(directions) do
      map("n", "g" .. dir, "<C-w>" .. dir, { buffer = args.buf })
    end
    map("n", "-", "<Plug>NetrwBrowseUpDir", { buffer = args.buf, remap = true })
  end,
})

-- vim-which-key can parse command mappings, but needs the actual Lua callbacks.
local normal = {
  v = { name = "☰ NVIM" },
  m = { name = "☰ MODE" },
  q = { name = "☰ QUICKFIX / LOCLIST" },
  t = { name = "☰ TAB" },
  j = { name = "☰ JUMP" },
  s = { name = "☰ SEARCH" },
  l = {
    name = "☰ LANGUAGE",
    m = { name = "☰ Lint", q = "Ruff", a = "mypy" },
    a = { name = "☰ Add", i = "Import" },
    f = { name = "☰ Fix" },
  },
  b = { name = "☰ BUFFERS" },
  c = { name = "☰ COMMANDS" },
}
local visual = {}

local function leader(keys, label, action, also_visual)
  local entry = type(action) == "function" and { action, label } or label
  local group = normal
  local visual_group = also_visual and visual
  for key in keys:sub(1, -2):gmatch(".") do
    group = group[key]
    if visual_group then
      visual_group[key] = visual_group[key] or { name = group.name }
      visual_group = visual_group[key]
    end
  end
  local key = keys:sub(-1)
  group[key] = entry
  if visual_group then visual_group[key] = entry end
  map(also_visual and { "n", "x" } or "n", "<leader>" .. keys, action, silent)
end

leader("ve", "Edit configs", "<cmd>tabnew ~/.config/nvim/lua<CR>")
leader("vs", "Restart Neovim", "<cmd>restart!<CR>")
leader("vc", "Save session", "<cmd>mksession! .s.vim<CR>")
leader("vq", "Save session and quit", "<cmd>mksession! .s.vim<CR><cmd>qa<CR>")
leader("vr", "Restore session", "<cmd>source .s.vim<CR>")
leader("mt", "Toggle Tagbar", "<cmd>TagbarToggle<CR>")

-- Prefer the current window's location list only while it is open.
local function list_command(loc, quickfix)
  local open = vim.fn.getloclist(0, { winid = 0 }).winid ~= 0
  vim.cmd(open and loc or quickfix)
end

leader("qr", "Reset diagnostics and clear quickfix", function()
  vim.diagnostic.reset()
  vim.fn.setqflist({})
end)
leader("qd", "Diagnostics to location list", vim.diagnostic.setloclist)
leader("qC", "Copy location list to quickfix", function()
  vim.fn.setqflist(vim.fn.getloclist(0))
  vim.cmd.lclose()
  vim.cmd.copen()
end)
leader("qq", "Close list", function() list_command("lclose", "cclose") end)

for key, cmds in pairs({
  gC = { "ll", "cc" },
  gn = { "lnext", "cnext" },
  gN = { "lnfile", "cnfile" },
  gp = { "lprevious", "cprevious" },
  gP = { "lpfile", "cpfile" },
}) do
  map("n", key, function()
    list_command(cmds[1], cmds[2])
    vim.cmd("normal! zz")
  end, silent)
end

leader("tn", "New tab", "<cmd>tabnew<CR>")
leader("tm", "Move tab", ":tabmove ")
leader("tq", "Close tab", "<cmd>tabclose<CR>")
leader("jc", "Current buffer directory", "<cmd>e %:p:h<CR>")
leader("jn", "Notes", "<cmd>e .notes<CR>")
leader("jr", "Root directory", "<cmd>e .<CR>")

-- Search
local function populate_qf(cmd, efm)
  vim.fn.setqflist({}, " ", { lines = vim.fn.systemlist(cmd), efm = efm })
  vim.cmd.copen()
end

vim.api.nvim_create_user_command("CommandToQf", function(opts)
  populate_qf(opts.args, "%f")
end, { nargs = 1 })

vim.api.nvim_create_user_command("Rg", function(opts)
  local base = "rg --column --line-number --with-filename --no-heading --hidden "
  local ok = pcall(function()
    vim.fn["fzf#vim#grep"](base .. "--color=always " .. opts.args, 1, vim.fn["fzf#vim#with_preview"](), opts.bang and 1 or 0)
  end)
  if not ok then
    populate_qf(base .. opts.args, "%f:%l:%c:%m")
  end
end, {
  nargs = "+",
  bang = true,
  -- Built-in -complete=dir expands %, # and <cword> inside quoted patterns.
  complete = function(arg) return vim.fn.getcompletion(arg, "dir") end,
})

leader("sb", "Buffers", "<cmd>Buffers<CR>")
leader("sf", "Files", "<cmd>FZF<CR>")
leader("sh", "History", "<cmd>History<CR>")
leader("st", "Tags", "<cmd>Tags<CR>")

local function search_text(prompt)
  if vim.fn.mode() ~= "n" then
    vim.cmd([[silent normal! "iy]])
    return (vim.fn.getreg("i"):gsub("\n+$", ""))
  end
  vim.fn.inputsave()
  local text = vim.fn.input(prompt .. ": ")
  vim.fn.inputrestore()
  return text
end

leader("sl", "Exact in buffer", function()
  local text = search_text("exact")
  if text == "" then return end
  text = vim.fn.escape(text, "/\\")
  vim.fn.setreg("i", (text:gsub("\n", "\\n")))
  vim.fn.feedkeys("/\\C\\V" .. vim.keycode("<C-r><C-o>i"), "n")
end, true)

for key, spec in pairs({
  sc = { label = "Custom Rg options", prompt = "search", flags = "-S", edit = true },
  sr = { label = "PCRE2 regex", prompt = "regex", flags = "--pcre2", edit = true },
  se = { label = "Exact", prompt = "exact", flags = "-F" },
  sw = { label = "Exact words", prompt = "words", flags = "-F -w" },
}) do
  leader(key, spec.label, function()
    local text = search_text(spec.prompt)
    if text == "" then return end
    local multiline = text:find("\n", 1, true)
    local prefix = "--no-ignore-vcs " .. spec.flags .. (multiline and " -U" or "") .. " -- "
    if spec.edit then
      -- Paste literally so tabs and other input are never executed as keys.
      vim.fn.setreg("i", (text:gsub("\n", "\\n")))
      vim.fn.feedkeys(":Rg " .. prefix .. vim.keycode("<C-r><C-o>=shellescape(@i)<CR>"), "n")
    else
      vim.fn.setreg("i", text)
      local args = prefix .. vim.fn.shellescape(text)
      -- Literal newlines are safe in structured arguments, but not in Ex history.
      if not multiline then vim.fn.histadd("cmd", "Rg " .. args) end
      vim.cmd.Rg({ args = { args } })
    end
  end, key ~= "sc")
end

leader("lff", "Format", function() require("conform").format() end)
leader("lfi", "Sort imports", function()
  require("conform").format({ formatters = { "isort" } })
end)
leader("bq", "Delete hidden buffers", "<cmd>Bdelete hidden<CR>")

local function copy_path(with_line)
  local path = vim.fn.expand("%")
  if with_line then path = path .. ":" .. vim.fn.line(".") end
  vim.fn.setreg("0", path)
  vim.fn.setreg("+", path)
end

leader("cp", "Copy file path", function() copy_path(false) end)
leader("cP", "Copy file path and line", function() copy_path(true) end)
leader("ct", "Trim trailing whitespace", "<cmd>%s/\\s\\+$//g<CR>")

vim.fn["which_key#register"]("<Space>", normal, "n")
vim.fn["which_key#register"]("<Space>", visual, "v")
map("n", "<leader>", "<cmd>WhichKey '<Space>'<CR>", silent)
-- Leave Visual mode so which-key's gv restores the current selection.
map("x", "<leader>", ":WhichKeyVisual '<Space>'<CR>", silent)
