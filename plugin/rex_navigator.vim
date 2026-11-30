" Maps <C-h/j/k/l> to switch Vim splits in the given direction. If there are
" no more windows in that direction, forwards the operation to Rex.
" Modelled on christoomey/vim-tmux-navigator.

if exists("g:loaded_rex_navigator") || &cp || v:version < 700
  finish
endif
let g:loaded_rex_navigator = 1

function! s:VimNavigate(direction)
  try
    execute 'wincmd ' . a:direction
  catch
    echohl ErrorMsg | echo 'E11: Invalid in command-line window; <CR> executes, CTRL-C quits: wincmd k' | echohl None
  endtry
endfunction

if !get(g:, 'rex_navigator_no_mappings', 0)
  nnoremap <silent> <c-h> :<C-U>RexNavigateLeft<cr>
  nnoremap <silent> <c-j> :<C-U>RexNavigateDown<cr>
  nnoremap <silent> <c-k> :<C-U>RexNavigateUp<cr>
  nnoremap <silent> <c-l> :<C-U>RexNavigateRight<cr>

  if !get(g:, 'rex_navigator_disable_netrw_workaround', 0)
    if !exists('g:Netrw_UserMaps')
      let g:Netrw_UserMaps = [['<C-l>', '<C-U>RexNavigateRight<cr>']]
    else
      echohl ErrorMsg | echo 'vim-rex-navigator conflicts with netrw <C-l> mapping. Add `let g:rex_navigator_disable_netrw_workaround = 1` to suppress this warning.' | echohl None
    endif
  endif
endif

" Rex sets REX_BLOCK in every pane it opens.
if empty($REX_BLOCK)
  command! RexNavigateLeft call s:VimNavigate('h')
  command! RexNavigateDown call s:VimNavigate('j')
  command! RexNavigateUp call s:VimNavigate('k')
  command! RexNavigateRight call s:VimNavigate('l')
  finish
endif

command! RexNavigateLeft call s:RexAwareNavigate('h')
command! RexNavigateDown call s:RexAwareNavigate('j')
command! RexNavigateUp call s:RexAwareNavigate('k')
command! RexNavigateRight call s:RexAwareNavigate('l')

if !exists("g:rex_navigator_save_on_switch")
  let g:rex_navigator_save_on_switch = 0
endif

if !exists("g:rex_navigator_no_wrap")
  let g:rex_navigator_no_wrap = 0
endif

if !exists("g:rex_navigator_executable")
  let g:rex_navigator_executable = 'rex'
endif

let s:rex_direction = {'h': 'left', 'j': 'down', 'k': 'up', 'l': 'right'}

function! s:RexCommand(args)
  let cmd = shellescape(g:rex_navigator_executable) . ' ' . a:args
  let l:x=&shellcmdflag
  let &shellcmdflag='-c'
  let retval=system(cmd)
  let &shellcmdflag=l:x
  return retval
endfunction

function! s:RexNavigatorProcessList()
  echo s:RexCommand('do -e ' . shellescape('return rex.block.call("com.superlogical.terminal", "process", {})'))
endfunction
command! RexNavigatorProcessList call s:RexNavigatorProcessList()

function! s:RexAwareNavigate(direction)
  let nr = winnr()
  call s:VimNavigate(a:direction)
  " Forward the switch to Rex when switching windows in Vim had no effect.
  if nr != winnr()
    return
  endif
  if g:rex_navigator_save_on_switch == 1
    try
      update " save the active buffer. See :help update
    catch /^Vim\%((\a\+)\)\=:E32/ " catches the no file name error
    endtry
  elseif g:rex_navigator_save_on_switch == 2
    try
      wall " save all the buffers. See :help wall
    catch /^Vim\%((\a\+)\)\=:E141/ " catches the no file name error
    endtry
  endif
  let args = 'focus ' . s:rex_direction[a:direction]
  if !g:rex_navigator_no_wrap
    let args .= ' --wrap'
  endif
  silent call s:RexCommand(args)
endfunction
