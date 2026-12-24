#!/usr/bin/env bash
# Linux-only logic harness. Requires host Clang, GNU Objective-C headers, libobjc and libBlocksRuntime.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
ln -s "$PWD" "$tmp/src"
cp Tests/Power39.{m,py} "$tmp"
cd "$tmp"
python3 Power39.py
python3 src/Tests/Tint35/harness.py
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
flags=()
if [[ "${1:-}" == --sanitize ]]; then
    flags+=(-fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer -no-pie)
    # Mock UI objects are owned for the entire host test process.
    export ASAN_OPTIONS=detect_leaks=0
fi
"${CC_OBJC:-clang}" "${flags[@]}" --ld-path=/usr/bin/ld -std=gnu11 -O1 -fblocks -fobjc-runtime=gcc -fconstant-string-class=NSString \
    -Werror -Wno-objc-missing-super-calls -I. -I"$inc" Power39.m -o tests "$lib" -L"$(dirname "$lib")" -lBlocksRuntime -Wl,-rpath,"$(dirname "$lib")" -lm
./tests
