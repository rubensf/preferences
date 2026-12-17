" ABOUTME: Sends file and line references from nvim to Claude Code.
" ABOUTME: Targets Claude sessions running in terminal buffers of this nvim.

" Terminal buffers in this nvim that have a claude process running inside,
" most recently focused first.
function! s:ClaudeTerms() abort
  let l:parent = {}
  let l:claudes = []
  for l:line in systemlist('ps -axo pid=,ppid=,comm=')
    let l:f = split(l:line)
    let l:parent[l:f[0]] = l:f[1]
    if fnamemodify(join(l:f[2:]), ':t') ==# 'claude'
      call add(l:claudes, l:f[0])
    endif
  endfor
  let l:ancestors = {}
  for l:pid in l:claudes
    while has_key(l:parent, l:pid)
      let l:ancestors[l:pid] = 1
      let l:pid = l:parent[l:pid]
    endwhile
  endfor
  let l:terms = filter(range(1, bufnr('$')), {_, b ->
        \ getbufvar(b, '&buftype') ==# 'terminal'
        \ && has_key(l:ancestors, getbufvar(b, 'terminal_job_pid', 0))})
  return sort(l:terms, {a, b ->
        \ getbufvar(b, 'claude_ref_focus', 0) - getbufvar(a, 'claude_ref_focus', 0)})
endfunction

" Number each focus so buffers can be ordered by the latest one.
let s:focus_count = get(s:, 'focus_count', 0)
function! s:MarkFocus() abort
  let s:focus_count += 1
  let b:claude_ref_focus = s:focus_count
endfunction

" Type @file#Lstart-end into a Claude prompt, and copy it to the given register.
function! AskClaude(register, first, last) abort
  let l:ref = '@' . expand('%:p') . '#L' . a:first
  if a:last != a:first
    let l:ref .= '-' . a:last
  endif
  call setreg(a:register, l:ref . ' ')
  let l:terms = s:ClaudeTerms()
  let l:here = filter(copy(l:terms), 'bufwinnr(v:val) > 0')
  if len(l:here) == 1
    let l:terms = l:here
  endif
  if empty(l:terms)
    echo 'No Claude terminal here; copied ' . l:ref
    return
  endif
  let l:n = 1
  if len(l:terms) > 1
    echo join(map(copy(l:terms),
          \ {i, b -> (i + 1) . '. ' . getbufvar(b, 'term_title', bufname(b))}), "\n")
    let l:answer = input({'prompt': 'Send to [1]: ', 'cancelreturn': 'q'})
    let l:n = empty(l:answer) ? 1 : str2nr(l:answer)
    if l:n < 1 || l:n > len(l:terms)
      return
    endif
  endif
  let l:buf = l:terms[l:n - 1]
  call chansend(getbufvar(l:buf, '&channel'), "\e[200~" . l:ref . " \e[201~")
  let l:wins = win_findbuf(l:buf)
  if !empty(l:wins)
    call win_gotoid(l:wins[0])
    startinsert
  endif
endfunction

" Both send to Claude: ac also copies to the unnamed register, <leader>ac to
" the clipboard.
xnoremap <silent> ac :<C-u>call AskClaude('"', line("'<"), line("'>"))<CR>
xnoremap <silent> <leader>ac :<C-u>call AskClaude('+', line("'<"), line("'>"))<CR>
nnoremap <silent> <leader>ac :call AskClaude('+', line('.'), line('.'))<CR>

" vim-go maps ac per buffer, so Go buffers need their own mapping.
augroup claude_ref
  autocmd!
  autocmd WinEnter,BufEnter,TermOpen,TermEnter * call s:MarkFocus()
  autocmd FileType go xnoremap <buffer> <silent> ac :<C-u>call AskClaude('"', line("'<"), line("'>"))<CR>
augroup END
