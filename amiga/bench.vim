" Vim speed test.  Writes the times to g:bench_out (default
" Work:vim92/bench.txt) and quits.  Needs reltime(), and :syntime for one
" part: on AmigaOS 3 build with PROFILE=yes BUILD=huge.
" Run: vim -N -i NONE -n -S bench.vim
set nomore
let s:out = get(g:, 'bench_out', 'Work:vim92/bench.txt')
let s:dir = get(g:, 'bench_dir', 'Work:vim92/runtime')
let s:res = [has('amiga') ? 'amiga' : 'other']

func! s:T(name, t)
  call add(s:res, printf('%-32s %s', a:name, reltimestr(reltime(a:t))))
  call writefile(s:res, s:out)
endfunc

func! s:Scroll(name, n)
  normal! gg
  redraw
  let t = reltime()
  for i in range(a:n)
    exe "normal! \<C-E>"
    redraw
  endfor
  call s:T(a:name, t)
endfunc

func! s:Repaint(name, n)
  let t = reltime()
  for i in range(a:n)
    redraw!
  endfor
  call s:T(a:name, t)
endfunc

call s:T('start', reltime())

" Plain Vim script, to compare the CPU speed.
let t = reltime()
let x = 0
for i in range(20000)
  let x += i
endfor
call s:T('script loop 20000', t)

" Many small allocations.
let t = reltime()
for i in range(5000)
  let s = repeat('x', 40) .. i
endfor
call s:T('alloc 5000 strings', t)

" Help with full syntax (examples highlighted with vim.vim).
syntax on
let t = reltime()
help
only
redraw
call s:T('help load (syntax on)', t)
call s:Scroll('help scroll 60 (syntax on)', 60)
call s:Repaint('help redraw! x10 (syntax on)', 10)

" The same without syntax.
setlocal syntax=OFF
call s:Scroll('help scroll 60 (syntax off)', 60)
call s:Repaint('help redraw! x10 (syntax off)', 10)

" Help syntax without the Vim example highlighting.
let g:help_example_languages = {}
let t = reltime()
setlocal syntax=help
redraw
call s:T('help syntax reload (no examples)', t)
call s:Scroll('help scroll 60 (no examples)', 60)

" Which patterns cost the most.
syntime clear
syntime on
call s:Scroll('help scroll 60 (with syntime)', 60)
syntime off
redir => s:st
silent syntime report
redir END
call extend(s:res, split(s:st, "\n")[:25])
call writefile(s:res, s:out)

" Directory browsing.
let t = reltime()
exe 'Explore ' .. s:dir
redraw
call s:T('netrw list ' .. s:dir, t)
let t = reltime()
normal -
redraw
call s:T('netrw go up', t)
call add(s:res, 'now in ' .. get(b:, 'netrw_curdir', '?'))
call add(s:res, 'done')
call writefile(s:res, s:out)
qa!
