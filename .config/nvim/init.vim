let mapleader = " "
let maplocalleader = " "

" Disable Neovim 0.13's built-in dir plugin: lazy.nvim sources plugin/*.lua
" alphabetically before plugin/*.vim, so dir.lua runs before netrwPlugin.vim
" and leaks its buffer-local :bcd into netrw's sticky window-local :lcd.
let g:loaded_nvim_dir_plugin = 1

lua require('plugins')
lua require('init_config')
lua require('keybindings')
lua require('python')
lua require('search')
lua require('lualine_config')
lua require('lsp')

if strlen($NVIM_PYTHON3_HOST_PROG) > 0
    let g:loaded_python_provider = 0
    let g:python3_host_prog = $NVIM_PYTHON3_HOST_PROG
endif
