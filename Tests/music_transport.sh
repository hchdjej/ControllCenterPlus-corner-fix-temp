#!/usr/bin/env bash
# Optional Linux Objective-C tests, same compiler/runtime as theme36.sh.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
ln -s "$PWD" "$tmp/src"
cp Tests/Music60/{cases.m,mocks.py} "$tmp"
cd "$tmp"
python3 -B mocks.py
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O1 -fobjc-runtime=gcc -fconstant-string-class=NSString \
    -Werror -Wno-objc-missing-super-calls -I"$inc" cases.m -o tests "$lib" -Wl,-rpath,"$(dirname "$lib")" -lm
./tests
