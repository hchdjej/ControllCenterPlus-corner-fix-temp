#!/usr/bin/env bash
# Linux with Clang, gcc and the GNU Objective-C development package.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
ln -s "$root" src
inc="${OBJC_GCC_DIR:-$(gcc -print-libgcc-file-name | xargs dirname)}"
native=(-fobjc-runtime=gcc -fconstant-string-class=NSString -I. -I"$inc/include" -I src/Common)
python3 src/Tests/Tint35/harness.py
python3 src/Tests/panel117.py
python3 src/Tests/copies118.py
for test in Tint35/tests panel117 copies118; do
    clang "${native[@]}" "src/Tests/$test.m" "$inc/libobjc.a" -lm -o check
    ./check
done
