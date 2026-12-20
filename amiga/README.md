# Vim 9.2 for classic AmigaOS (m68k)

This is [Vim](https://www.vim.org) 9.2, the current release, built for classic
AmigaOS 3.x with [m68k-amigaos-gcc](https://github.com/AmigaPorts/m68k-amigaos-gcc)
and libnix. It runs in an AmigaShell window like any other CLI program and
gives you the whole modern Vim: Vim9 script, syntax highlighting for hundreds
of languages, the complete `:help`, plugins and packages, and the netrw file
browser.

Upstream Vim's makefile for AmigaOS 3 no longer compiled, and the result had
bugs that only show up on the 68k. This fork fixes them. The list
[below](#what-was-changed-and-why) explains each fix.

## Requirements

- AmigaOS 3.0 or newer (developed on Kickstart 3.1 with AmigaOS 3.9)
- a 68020 or better CPU. Plain 68000 builds are possible, see
  [Building](#building).
- a few megabytes of Fast RAM. The binary alone is 3.9 MB.
- about 40 MB of disk space for the runtime files, without the spell, lang
  and tutor directories. You can leave out more of them if you don't need
  them.
- no ixemul.library and no other libraries (`-noixemul`)

Vim switches to its own 256 KB stack at startup, so you don't have to raise
`Stack` first.

## Installing

1. Put the `vim` binary anywhere, for example in `Work:vim92/`, or in `C:`.
2. Copy the `runtime` directory of this repository next to it, for example
   to `Work:vim92/runtime`. You can leave out `runtime/doc` if you don't want
   `:help`, and `runtime/spell`, `runtime/lang` and `runtime/tutor` if you
   don't need them.
3. Copy [`amiga/vimrc`](vimrc) to `runtime/vimrc`. It holds two settings that
   make Vim much faster on a 68k; see [Speed](#speed).
4. Tell Vim where its runtime files are. Vim looks for them in `VIM:`, so add
   this line to `S:User-Startup` and reboot:

   ```
   Assign VIM: Work:vim92/runtime
   ```

   Without it Vim still edits files, but it reports
   `E1187: Failed to source defaults.vim` and has no syntax highlighting,
   no `:help` and no plugins.

Then open an AmigaShell and start editing:

```
1.Work:> vim92/vim s:user-startup
```

Your own settings go in `S:.vimrc`, `HOME:.vimrc` or `VIM:.vimrc`. Plugins
go in `VIM:vimfiles`. That folder is the Amiga's `~/.vim`.

## Tested on

PiMiga 5 (AmigaOS 3.9) running in [Amiberry](https://amiberry.com) 8.5 as a
68040 with JIT and an RTG screen, in the standard AmigaShell console. All of
these work:

- editing, saving and the cursor keys
- syntax highlighting
- `:help`, which itself runs Vim9 script
- `:Explore` and `:e Work:vim92`: the netrw directory browser lists the
  directory and enters subdirectories. Going up with `-` was checked under
  [vamos](https://github.com/cnvogelg/amitools).

It has not been tried on real hardware yet.

## Speed

A 68k is roughly a hundred times slower than a current PC. Vim 9.2 is a
much bigger program than the Vim 5 and 6 that Amigas used to run, so some of
its features are heavy. The times below come from
[`amiga/bench.vim`](bench.vim), run first on the emulated 68040 described
above and then on the PC that hosted it:

| What | Amiga | PC |
|------|------:|---:|
| Vim script loop, 20000 rounds | 3.31 s | 0.031 s |
| load `:help` with syntax on | 2.83 s | 0.050 s |
| scroll 60 lines of `:help`, syntax on | 1.68 s | 0.058 s |
| the same with syntax off | 0.12 s | 0.004 s |
| netrw: list `runtime/` | 2.48 s | 0.028 s |

At about 28 ms a line, scrolling help with key repeat was slower than the
keys came in, and the screen stuttered. [`amiga/vimrc`](vimrc) fixes that.
On the PC it makes help scrolling about 2.5 times faster. On the Amiga,
scrolling `:help` is smooth with it:

```vim
set regexpengine=1                  " the backtracking regexp engine
let g:help_example_languages = {}   " no Vim highlighting of help examples
```

- The backtracking regexp engine is about twice as fast as the default NFA
  engine on the help syntax patterns. Some of those patterns use
  look-behind, which the NFA engine is slow at.
- Help files highlight their Vim code examples with the complete Vim syntax,
  and load it three times. Leaving that out halves the work.

If scrolling still feels slow with some file type, `:syntax off` makes it
fast again.

With the whole `amiga/vimrc` in place (it also makes netrw keep directory
listings), the same emulated 68040 gives:

| What | Amiga |
|------|------:|
| load `:help` | 0.92 s |
| scroll 60 lines of `:help` | 0.16 s |
| load a 64 KB C file | 0.40 s |
| scroll 100 lines of it, syntax on | 0.23 s |
| netrw: list `runtime/` | 2.9 s |
| netrw: list it again (cached) | 0.23 s |

Compiler options were compared too. `-O3` (the default) was a few percent
faster than `-O2`, `-O2 -m68040` and `-Os`, so they are not worth it; the
binary built with `-Os` is 1.5 MB smaller, though. Pick the level with
`OPT=`, for example `OPT=-Os`.

A real 68030 is probably several times slower than this emulated 68040. On
such a machine, turn syntax highlighting off for big files.

## What was changed and why

All changes are in the first commits on the `amiga` branch, on top of
upstream Vim 9.2.1541.

### Build fixes

- **`src/Make_ami.mak`**: the `PC`, `UP`, `BC` and `ospeed` termcap
  variables were defined both in Vim and in libnix, and the link failed.
  They are now `extern` (`-DUP_BC_PC_EXTERN -DOSPEED_EXTERN`).
- **`src/misc1.c`**: `system()` and `systemlist()` with a list argument call
  `mch_get_cmd_output_direct()`, which only Unix and Windows have. On other
  systems the list is now joined into one command line for the shell.
- **`src/os_amiga.c`**: `get_fib()` returned without a value on an
  out-of-memory error, and `mch_expandpath()` could return an uninitialized
  match count.
- **`AMIGA_CPU`**: a new make variable to pick the CPU. For example,
  `AMIGA_CPU=-m68020-60` builds code for the 68020 and up.

### The stack size was ignored

`os_amiga.c` asks for a 256 KB stack with `__stack`. libnix only honours
that when its stack-swap module is linked in. Nothing pulled the module in,
so Vim ran on whatever stack the shell gave it, 4 KB by default. The link
now forces the module in with `-Wl,-u,___stkinit`.

### Vim9 `while` loops restarted the function (m68k only)

**`src/vim9cmds.c`**: `:help` froze, and so did everything else that ran
Vim9 code with a `while` loop and a `break`. The compiler patches the jump
target of a `while` through the `jump` member of a union. That is fine where
`int` is 4-byte aligned. On the 68k, gcc aligns `int` to 2 bytes, so the
`while_end` field of the `while` instruction sits at a different offset than
`jump_where`. The patched value landed in the wrong field, and the loop end
jumped to instruction 0, the start of the function. The fix writes the
`while` instruction's own field.

### Packages: no `**` on the Amiga

**`src/scriptfile.c`**: `:packadd` looks for plugins with
`plugin/**/*.vim`. The Amiga file name expansion does not support `**`, so
no package plugin loaded at all, netrw included. As on VMS, it now uses
`plugin/*.vim`.

### Memory allocation

**`src/os_amiga.c`**: libnix's `malloc()` takes memory from the system in
blocks of `__MEMORY_STEP` bytes (16 KB by default) and can walk the list of
blocks on every allocation. Vim needs several megabytes, so that made
hundreds of blocks. It now asks for 256 KB blocks.

### netrw and AmigaDOS paths

**`runtime/pack/dist/opt/netrw`**: netrw assumed Unix paths.

- An absolute path was one that starts with `/`, so `:Explore Work:vim92`
  was treated as relative and nothing happened. netrw now uses
  `isabsolutepath()`, which understands `Volume:`.
- It appended `/` to the current directory. On the Amiga, `Work:/` is the
  parent of `Work:`, not `Work:` itself.
- It joined names as `Work:/file`, so in the root of a volume every
  directory looked like a plain file.
- Going up with `-` or `../` stayed in the same directory, because the
  Amiga branch of that code expected a path without a trailing `/`.
- `../` was listed twice.
- Every file was marked as executable (`*`). Almost every Amiga file has
  the `e` protection bit, so the mark carried no information and is no
  longer shown on the Amiga.

### Optional profiling build

`PROFILE=yes` adds `reltime()`, and together with `BUILD=huge` also
`:syntime` and `:profile`. libnix's `gettimeofday()` counts in 1/50 s, which
is too coarse to time anything, so this build gets the clock from
`timer.device` instead (`src/os_amiga_time.c`). The regexp time limit
(`'redrawtime'`) is never enforced, because there is no timer signal.

This build was used to find out where the time went on the Amiga. Run
`vim -S amiga/bench.vim` and the times are written to `Work:vim92/bench.txt`.

## Building

You need [m68k-amigaos-gcc](https://github.com/AmigaPorts/m68k-amigaos-gcc)
(bebbo's toolchain), with its `bin` directory in your `PATH`.

```sh
cd src
make -f Make_ami.mak UNM=AmigaOS3 CC=m68k-amigaos-gcc BUILD=normal \
     AMIGA_CPU=-m68020-60 -j$(nproc)
m68k-amigaos-strip vim
```

- `BUILD=normal` is a good fit for a 68k. `BUILD=huge` adds a few features
  and makes the binary larger.
- Leave out `AMIGA_CPU` for a binary that also runs on a plain 68000.
- For the profiling build add `PROFILE=yes` and use `BUILD=huge`.
- The makefile does not track header dependencies, so run `make clean`
  (with the same variables) after you change any options.

To make the Aminet archive (`amiga/dist/out/vim-amiga.lha` and its
`.readme`) from a finished build, you also need vamos from
[amitools](https://github.com/cnvogelg/amitools) and an Amiga `lha` binary:

```sh
AMINET_AUTHOR="Your Name" AMINET_UPLOADER="you@example.com" \
AMIGA_LHA=/path/to/lha amiga/dist/mkdist.sh
```

It leaves out the test files and what needs a GUI or a network, and puts
`amiga/vimrc` in as `runtime/vimrc`.

## Known limitations

- No `+timers`, `+job` or `+channel`. These need Unix or Windows.
- `executable()` cannot tell what is executable on AmigaOS 3. It returns
  -1, which counts as true.
- `system()` with a list joins the arguments with spaces, so arguments that
  contain spaces must be quoted.
- Remote file access in netrw (ftp, scp, http) has not been tried.

## License

Vim is Charityware, see [`LICENSE`](../LICENSE) and `:help uganda`. The
changes in this fork are under the same license.
