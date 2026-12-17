" Easy delete branches
nnoremap <silent> <leader>d :Git branch -D <C-R><C-A><CR>
" Browse
nnoremap <silent> <leader>G :GBrowse main:%<CR>
vnoremap <silent> <leader>G :GBrowse main:%<CR>

function! FreshBlame() abort
  unlet! g:loaded_fugitive b:git_dir
  runtime plugin/fugitive.vim
  Git blame
endfunction
nnoremap <silent> <leader>B :call FreshBlame()<CR>
vnoremap <silent> <leader>B :Git blame<CR>
