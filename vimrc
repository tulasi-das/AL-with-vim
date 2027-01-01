" ============================================================
" LEADER KEYS - SET BEFORE PLUGINS
" ============================================================

let mapleader = " "
let maplocalleader = " "

" ============================================================
" GENERAL VIM SETTINGS
" ============================================================

set nocompatible
set number
set relativenumber
set cursorline
set showmatch
set mouse=a
set hidden
set encoding=utf-8
set termguicolors

set tabstop=4
set shiftwidth=4
set softtabstop=4
set expandtab
set autoindent
set smartindent

set ignorecase
set smartcase
set incsearch
set hlsearch

set completeopt=menuone,noinsert,noselect
set signcolumn=yes

syntax enable
filetype plugin indent on

let $PATH = expand('~/.dotnet/tools') . ':' . $PATH

" Cursor shape
let &t_SI = "\e[6 q"
let &t_SR = "\e[4 q"
let &t_EI = "\e[2 q"

" ============================================================
" BUFFER NAVIGATION
" ============================================================

nnoremap <S-h> :bprevious<CR>
nnoremap <S-l> :bnext<CR>

" ============================================================
" SPLIT WINDOWS
" ============================================================

nnoremap <leader>v :vsplit<CR>
nnoremap <leader>s :split<CR>

nnoremap <leader>h <C-w>h
nnoremap <leader>j <C-w>j
nnoremap <leader>k <C-w>k
nnoremap <leader>l <C-w>l

nnoremap <leader>x :close<CR>
nnoremap <leader>o :only<CR>
nnoremap <leader>q :bd<CR>
nnoremap <leader>Q :qa<CR>

" ============================================================
" VISUAL MODE
" ============================================================

vnoremap < <gv
vnoremap > >gv
vnoremap J :move '>+1<CR>gv=gv
vnoremap K :move '<-2<CR>gv=gv

" ============================================================
" INSERT MODE:
" ============================================================

inoremap jj <Esc>
" Choose AL language server
let g:al_lsp_backend = 'microsoft'
" let g:al_lsp_backend = 'altool'

" ============================================================
" PLUGINS
" ============================================================

call plug#begin('~/.vim/plugged')

" Language server
Plug 'prabirshrestha/vim-lsp'

" Git integration
Plug 'tpope/vim-fugitive'
" Comment toggling
Plug 'tpope/vim-commentary'

" File explorer
Plug 'preservim/nerdtree'

" Business Central AL development
Plug 'tulasi-das/AL-with-vim'

Plug 'junegunn/fzf', { 'do': { -> fzf#install() } }
Plug 'junegunn/fzf.vim'

call plug#end()

" ============================================================
" GIT CONFIGURATION
" ============================================================

" Always show statusline
set laststatus=2

" Show current Git branch in statusline
set statusline=%<%f\ %h%m%r%{FugitiveStatusline()}%=%-14.(%l,%c%V%)\ %P

" ============================================================
" GIT SHORTCUTS
" ============================================================

" Git status
nnoremap <leader>gg :Git<CR>

" Git blame
nnoremap <leader>gb :Git blame<CR>

" Diff current file
nnoremap <leader>gf :Gdiffsplit<CR>

" Git history
nnoremap <leader>gl :Git log<CR>

" Commit
nnoremap <leader>gc :Git commit<CR>

" Push
nnoremap <leader>gp :Git push<CR>

" Pull
nnoremap <leader>gP :Git pull<CR>


" ============================================================
" STATUS BAR - ABSOLUTE PATH + GIT BRANCH
" ============================================================

set laststatus=2
set noshowmode

set statusline=
set statusline+=%{expand('%:p')}
set statusline+=\ %h%m%r
set statusline+=\ %{FugitiveStatusline()}
set statusline+=%=
set statusline+=\ Line:%l/%L
set statusline+=\ Col:%c
set statusline+=\ %P

" ============================================================
" NERDTree - FILE EXPLORER SIDEBAR
" ============================================================

" Toggle file explorer
nnoremap <leader>e :NERDTreeToggle<CR>

" Open NERDTree automatically when Vim starts
" set NERDTreeShowHidden=1

" Show hidden files
let NERDTreeShowHidden=1

" Keep focus in editor when opening
let NERDTreeQuitOnOpen=0

" Close Vim if NERDTree is the only remaining window
let NERDTreeQuitOnOpen=0

" Show Git status indicators if supported
let NERDTreeWinSize=30

let g:lsp_log_file = expand('~/vim-lsp.log')

"===================================================
" File search
nnoremap <C-p> :Files<CR>

" Command palette
nnoremap <leader>p :Commands<CR>

" Buffers
nnoremap <leader>b :Buffers<CR>

" Recent files
nnoremap <leader>h :History<CR>

" Project search
nnoremap <leader>f :Rg<CR>

" Search mappings
nnoremap <leader>m :Maps<CR>

" Search current file
nnoremap <leader>l :BLines<CR>
"====================================================

" Automatically change to Git project root
function! ChangeToGitRoot()
    let gitroot = finddir('.git', expand('%:p:h') . ';')

    if !empty(gitroot)
        execute 'cd ' . fnameescape(fnamemodify(gitroot, ':h'))
    endif
endfunction

autocmd VimEnter * call ChangeToGitRoot()

" ============================================================
" END OF VIMRC
" ============================================================
