#!/usr/bin/env bash
# Linux only. Compile the real host selection and lifecycle logic with
# synthetic UIKit objects and capture the arguments passed to the renderer.
set -eu
cd "$(dirname "$0")"/..
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
ln -s "$PWD" "$tmp/src"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
sed -e '/^#import/d' -e 's/__weak //g' -e 's/__bridge //g' -e 's/p\[@"ccbRadiusValue"\]/nil/g' Runtime/ModuleGlow.m > "$tmp/logic.inc"
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O1 -fblocks -fobjc-runtime=gcc -fconstant-string-class=NSString     -Werror -I"$tmp" -idirafter "$inc" Tests/GlowHosts45.m -o "$tmp/check" "$lib" -L"$(dirname "$lib")" -lBlocksRuntime -Wl,-rpath,"$(dirname "$lib")" -lm
"$tmp/check"
