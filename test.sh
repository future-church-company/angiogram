#!/bin/bash
# Takes the README's own steps ("Try it") and looks at the picture. On Linux also the hard test, linux/abuse.sh.
# Install what the README lists first, and ImageMagick on Linux. Linux draws through wgpu-native, a Mac through Metal: run it on both before a release.
set -euo pipefail
cd "$(dirname "$0")"
rm -f hello.png
if [ "$(uname)" = Darwin ]; then
    bash examples/mac.sh
    build-mac/hello /System/Library/Fonts/Supplemental/Arial.ttf hello.png
    file hello.png | grep "PNG image"
    echo "all is well"; exit 0
fi

mkdir -p build; rm -rf wgpu
sed -n '/^## Try it/,/^```$/p' README.md | sed -n '/^```sh$/,/^```$/p' | grep -v '^```' | grep -v '^git clone' | grep -v '^sudo apt-get' >build/steps.sh
[ -s build/steps.sh ] || { echo "FAILED: the README has no steps under Try it"; exit 1; }
set -x; . build/steps.sh; { set +x; } 2>/dev/null
WGPU=$PWD/wgpu CC="${CC:-clang-19}" timeout 480 linux/abuse.sh /usr/share/fonts/truetype/dejavu/DejaVuSans.ttf

# Is it what the README says?
at() { convert hello.png -depth 8 -format "%[hex:p{$1}]" info: | cut -c1-6; }
identify hello.png
failed=0
is() { got=$(at "$1"); if [ "$got" = "$2" ]; then echo "ok: $3"; else echo "FAILED: $3: $got, not $2"; failed=1; fi; }
is 10,10 FFFFFF "white ground"
is 500,200 E23B24 "the red box"
is 41,41 FFFFFF "its corner is round"
is 500,300 111112 "the line"
n=$(convert hello.png -crop 480x80+80+80 -fuzz 5% -fill black +opaque white -fill white -opaque white -format '%[fx:int(mean*w*h)]' info:)
echo "white pixels where the words are: $n"; [ "$n" -gt 800 ] || { echo "FAILED: no words"; failed=1; }
[ $failed = 0 ] && echo "all is well" || exit 1
