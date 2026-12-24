#!/usr/bin/env bash
# Linux-only logic harness. Requires host Clang, GNU Objective-C headers and libobjc.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
ln -s "$PWD" "$tmp/src"
cp Tests/Tint35/{harness.py,mocks.h,tests.m} "$tmp"
cd "$tmp"
python3 harness.py
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O1 -fobjc-runtime=gcc -fconstant-string-class=NSString \
    -Werror -Wno-objc-missing-super-calls -I"$inc" tests.m -o tests "$lib" -Wl,-rpath,"$(dirname "$lib")" -lm
./tests
