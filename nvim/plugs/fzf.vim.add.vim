nnoremap <silent> <Leader>p :Files<CR>
nnoremap <silent> <Leader>g :GFiles<CR>
nnoremap <silent> <Leader>s :GFiles?<CR>
nnoremap <silent> <Leader>w :Windows<CR>
nnoremap <silent> <Leader>m :Maps<CR>

nnoremap <silent> <Leader>ag :Ag <C-R><C-W><CR>
nnoremap <silent> <Leader>aG :Ag! <C-R><C-W><CR>
vnoremap <silent> ag "oy:Ag <C-R>o<CR>

" Shortcuts to complete items during typing.
imap <c-x><c-k> <plug>(fzf-complete-word)
imap <c-x><c-f> <plug>(fzf-complete-path)
imap <c-x><c-l> <plug>(fzf-complete-line)

" Buffer list that shows terminals by title instead of term://dir//pid:shell.
" Wraps text in the terminal colour of a highlight group.
function! s:Paint(text, group) abort
  let l:mode = &termguicolors ? 'gui' : 'cterm'
  let l:color = synIDattr(synIDtrans(hlID(a:group)), 'fg', l:mode)
  if l:color =~# '^#\x\{6}$'
    let l:rgb = map([l:color[1:2], l:color[3:4], l:color[5:6]], 'str2nr(v:val, 16)')
    let l:code = '2;' . join(l:rgb, ';')
  elseif l:color =~# '^\d\+$'
    let l:code = '5;' . l:color
  else
    return a:text
  endif
  return printf("\x1b[38;%sm%s\x1b[m", l:code, a:text)
endfunction

" Fields: buffer number, file to preview, styled number and marker, styled name.
" Only the last two are shown.
function! s:BufferLine(buf) abort
  let l:name = empty(a:buf.name) ? '[No Name]' : fnamemodify(a:buf.name, ':~:.')
  let l:preview = fnamemodify(a:buf.name, ':p')
  if getbufvar(a:buf.bufnr, '&buftype') ==# 'terminal'
    let l:name = s:Paint('term:', 'Comment') . ' ' . getbufvar(a:buf.bufnr, 'term_title', l:name)
    let l:text = getbufline(a:buf.bufnr, max([1, a:buf.linecount - 200]), '$')
    while !empty(l:text) && l:text[-1] =~# '^\s*$'
      call remove(l:text, -1)
    endwhile
    " Keep only what fits the preview pane (40% of the screen) so the newest lines show.
    let l:rows = max([5, &lines * 4 / 10 - 4])
    let l:preview = tempname()
    call writefile(l:text[max([0, len(l:text) - l:rows]):], l:preview)
    call add(s:previews, l:preview)
  endif
  let l:marker = a:buf.bufnr == bufnr('') ? s:Paint('%', 'Conditional')
        \ : a:buf.bufnr == bufnr('#') ? s:Paint('#', 'Special') : ' '
  let l:number = '[' . s:Paint(a:buf.bufnr, 'Number') . '] ' . l:marker
  let l:changed = a:buf.changed ? s:Paint(' [+]', 'Exception') : ''
  return join([a:buf.bufnr, l:preview, l:number, l:name . l:changed], "\t")
endfunction

function! s:OpenBuffer(lines) abort
  let l:buf = str2nr(a:lines[1])
  let l:wins = win_findbuf(l:buf)
  if empty(a:lines[0]) && !empty(l:wins)
    call win_gotoid(l:wins[0])
    return
  endif
  let l:split = {'ctrl-t': 'tab split', 'ctrl-x': 'split', 'ctrl-v': 'vsplit'}
  execute get(l:split, a:lines[0], '')
  execute 'buffer' l:buf
endfunction

" Closes the buffers marked with ctrl-alt-x and deletes the terminal snapshots.
function! s:FinishPicker(marked, code) abort
  call map(s:previews, 'delete(v:val)')
  let s:previews = []
  let l:kept = []
  for l:buf in map(filereadable(a:marked) ? readfile(a:marked) : [], 'str2nr(v:val)')
    silent! execute 'bdelete' l:buf
    if buflisted(l:buf)
      call add(l:kept, l:buf)
    endif
  endfor
  call delete(a:marked)
  if !empty(l:kept)
    echomsg 'Not closed (unsaved or still running): ' . join(l:kept, ', ')
  endif
endfunction

let s:previews = []
function! PickBuffer() abort
  let l:marked = tempname()
  let l:bufs = sort(getbufinfo({'buflisted': 1}), {a, b -> b.lastused - a.lastused})
  let l:keys = [['C-A-X', 'Unload'], ['Enter', 'Open'], ['C-X', 'HSplit'], ['C-V', 'VSplit'], ['C-T', 'Tab']]
  let l:footer = join(map(l:keys, 's:Paint(v:val[0], "Special") . " " . v:val[1]'), '  ')
  " Start on the previous buffer when the current one is listed first.
  let l:start = !empty(l:bufs) && l:bufs[0].bufnr == bufnr('') ? ['--sync', '--bind', 'start:pos:2'] : []
  call fzf#run(fzf#wrap('buffers', fzf#vim#with_preview({
        \ 'source': map(l:bufs, 's:BufferLine(v:val)'),
        \ 'sink*': function('s:OpenBuffer'),
        \ 'exit': function('s:FinishPicker', [l:marked]),
        \ 'placeholder': '{2}',
        \ 'options': ['--prompt', 'Buf> ', '--delimiter', '\t', '--with-nth', '3..', '--ansi', '--footer', l:footer,
        \             '--tiebreak', 'index', '--expect', 'ctrl-t,ctrl-x,ctrl-v',
        \             '--bind', 'ctrl-alt-x:execute-silent(echo {1} >> ' . fzf#shellescape(l:marked) . ')+exclude'] + l:start})))
endfunction
nnoremap <silent> <Leader>b :call PickBuffer()<CR>
