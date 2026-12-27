#!/bin/sh
# Build the Aminet archive: amiga/dist/out/vim-amiga.lha + vim-amiga.readme
#
#   AMINET_AUTHOR="Your Name" AMINET_UPLOADER="you@example.com" \
#   AMIGA_LHA=/path/to/lha amiga/dist/mkdist.sh
#
# Needs a finished build in src/ (see amiga/README.md), vamos (amitools) and
# an Amiga LhA binary, so the archive is packed natively with Amiga
# protection bits.
set -e
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
strip="${AMIGA_GCC:-$HOME/opt/amiga-gcc}/bin/m68k-amigaos-strip"
vamos="${VAMOS:-vamos}"
lha="${AMIGA_LHA:?set AMIGA_LHA to an Amiga LhA executable}"
: "${AMINET_AUTHOR:?set AMINET_AUTHOR}" "${AMINET_UPLOADER:?set AMINET_UPLOADER}"

major=$(sed -n 's/^#define VIM_VERSION_MAJOR[ \t]*\([0-9]*\).*/\1/p' "$root/src/version.h")
minor=$(sed -n 's/^#define VIM_VERSION_MINOR[ \t]*\([0-9]*\).*/\1/p' "$root/src/version.h")
patch=$(awk '/static int included_patches/ {f=1; next} f && /^[ \t]*[0-9]+,/ {gsub(/[ \t,]/, ""); print; exit}' "$root/src/version.c")
version="$major.$minor.$patch"
date=$(date +%Y-%m-%d)

out="$here/out"
rm -rf "$out"
mkdir -p "$out/Vim"
"$strip" -o "$out/Vim/vim" "$root/src/vim"
chmod 755 "$out/Vim/vim"         # vamos turns the x bit into the Amiga e bit

# The runtime files, without tests, build files and what needs a GUI or a
# network (menu translations, toolbar bitmaps, spell file sources).
rsync -a "$root/runtime/" "$out/Vim/runtime/" \
  --exclude testdir --exclude 'Make*' --exclude Makefile \
  --exclude lang --exclude spell --exclude bitmaps --exclude tools \
  --exclude '*.1' --exclude '*.desktop' --exclude '*.png' --exclude '*.ico' \
  --exclude '*.svg' --exclude '*.xpm' --exclude '*.bmp'
cp "$root/amiga/vimrc" "$out/Vim/runtime/vimrc"

cp "$root/amiga/README.md" "$out/Vim/ReadMe.md"
cp "$root/LICENSE" "$out/Vim/LICENSE"
# The S:User-Startup block amipkg installs (vim in C:, the runtime in
# SYS:Programs/Vim); a copy by hand uses the lines from the readme instead.
mkdir -p "$out/Vim/S"
printf '%s\n' 'Assign VIM: SYS:Programs/Vim/runtime' > "$out/Vim/S/User-Startup_Vim"
sed -e "s|@VERSION@|$version|g" -e "s|@DATE@|$date|g" \
    -e "s|@AUTHOR@|$AMINET_AUTHOR|g" -e "s|@UPLOADER@|$AMINET_UPLOADER|g" \
    "$here/vim-amiga.readme.in" > "$out/vim-amiga.readme"
cp "$out/vim-amiga.readme" "$out/Vim/vim-amiga.readme"

# pack with the Amiga LhA, running under vamos, from inside out/
cp "$lha" "$out/lha.amiga"
(cd "$out" && $vamos -C 68020 -m 8192 -q -- lha.amiga -r -x a vim-amiga.lha Vim)
rm "$out/lha.amiga"
ls -l "$out"
