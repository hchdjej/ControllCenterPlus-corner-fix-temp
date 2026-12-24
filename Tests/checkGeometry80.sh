#!/usr/bin/env bash
# Check all geometry in a shorter run under AddressSanitizer and UBSan.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$(getconf PATH):$PATH"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
gcc -std=c11 -Wall -Wextra -Werror -O1 -fopenmp -fno-omit-frame-pointer \
    -no-pie -fsanitize=address,undefined -fno-sanitize-recover=all Tests/pairs80.c -lm -o "$tmp/check"
OMP_NUM_THREADS=2 ASAN_OPTIONS=detect_leaks=0 "$tmp/check" 20
