#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$(getconf PATH):$PATH"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
sed '/^static Trial runTrial80/,$d' Tests/pairs80.c >"$tmp/visual.inc"
gcc -ITests -I"$tmp" -std=c11 -Wall -Wextra -Werror -O3 -march=native -fopenmp Tests/benchVisual80.c -lm -o "$tmp/visual"
"$tmp/visual"
