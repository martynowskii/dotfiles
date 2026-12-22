set relativenumber
set number

syntax on

set tabstop=2
set shiftwidth=2
set expandtab
set softtabstop=2

set autoindent
set smartindent

set list
set listchars=tab:>-,trail:·,space:·

set clipboard=unnamedplus
set mouse=a

if !has('gui_running') && &term =~# '^\(xterm\|screen\|tmux\|foot\)'
  let &t_ti .= "\<Esc>[2 q"
  let &t_SI = "\<Esc>[6 q"
  let &t_SR = "\<Esc>[4 q"
  let &t_EI = "\<Esc>[2 q"
  let &t_te .= "\<Esc>[0 q"
endif
