" ============================================================================
" VIM CONFIGURATION
" ============================================================================

" Disable compatibility with vi
set nocompatible

" Enable file type detection
filetype on
filetype plugin on
filetype indent on

" ============================================================================
" GENERAL SETTINGS
" ============================================================================

" Enable syntax highlighting
syntax on

" Line numbers
set number
set relativenumber

" Highlight cursor line
set cursorline

" Enable mouse support
set mouse=a

" Encoding
set encoding=utf-8

" Don't wrap lines
set nowrap

" Show matching brackets
set showmatch

" Search settings
set incsearch
set hlsearch
set ignorecase
set smartcase

" Tab settings
set tabstop=2
set shiftwidth=2
set expandtab
set smarttab
set autoindent
set smartindent

" Backspace behavior
set backspace=indent,eol,start

" Show command in bottom bar
set showcmd

" Visual autocomplete for command menu
set wildmenu
set wildmode=list:longest

" Redraw only when needed
set lazyredraw

" Folding
set foldenable
set foldlevelstart=10
set foldnestmax=10
set foldmethod=indent

" Split behavior
set splitbelow
set splitright

" Clipboard
set clipboard=unnamedplus

" Persistent undo
set undofile
set undodir=~/.vim/undodir

" Backup settings
set nobackup
set noswapfile

" Update time (for git gutter, etc.)
set updatetime=100

" ============================================================================
" KEY MAPPINGS
" ============================================================================

" Set leader key to space
let mapleader = " "

" Save file
nnoremap <leader>w :w<CR>

" Quit
nnoremap <leader>q :q<CR>

" Save and quit
nnoremap <leader>x :x<CR>

" Clear search highlighting
nnoremap <leader>h :nohlsearch<CR>

" Split navigation
nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l

" Resize splits
nnoremap <C-Left> :vertical resize -5<CR>
nnoremap <C-Right> :vertical resize +5<CR>
nnoremap <C-Up> :resize +5<CR>
nnoremap <C-Down> :resize -5<CR>

" Buffer navigation
nnoremap <leader>bn :bnext<CR>
nnoremap <leader>bp :bprevious<CR>
nnoremap <leader>bd :bdelete<CR>

" Move lines up/down
vnoremap J :m '>+1<CR>gv=gv
vnoremap K :m '<-2<CR>gv=gv

" ============================================================================
" VISUAL SETTINGS
" ============================================================================

" Color scheme (built-in)
colorscheme desert

" Status line
set laststatus=2
set statusline=
set statusline+=\ %F
set statusline+=\ %m
set statusline+=%=
set statusline+=\ %y
set statusline+=\ %p%%
set statusline+=\ %l:%c
set statusline+=\ 

" ============================================================================
" FILE TYPE SPECIFIC
" ============================================================================

" Ruby
autocmd FileType ruby setlocal tabstop=2 shiftwidth=2 expandtab

" JavaScript
autocmd FileType javascript setlocal tabstop=2 shiftwidth=2 expandtab

" HTML/ERB
autocmd FileType html,eruby setlocal tabstop=2 shiftwidth=2 expandtab

" CSS
autocmd FileType css,scss setlocal tabstop=2 shiftwidth=2 expandtab

" YAML
autocmd FileType yaml setlocal tabstop=2 shiftwidth=2 expandtab

" ============================================================================
" AUTO COMMANDS
" ============================================================================

" Remove trailing whitespace on save
autocmd BufWritePre * :%s/\s\+$//e

" Return to last edit position when opening files
autocmd BufReadPost *
    \ if line("'\"") > 0 && line("'\"") <= line("$") |
    \   exe "normal! g`\"" |
    \ endif

" Create undodir if it doesn't exist
if !isdirectory($HOME."/.vim/undodir")
    call mkdir($HOME."/.vim/undodir", "p", 0700)
endif
