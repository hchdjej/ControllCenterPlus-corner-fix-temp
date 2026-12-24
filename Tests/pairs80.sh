#!/usr/bin/env bash
# Default: 40000 x 50000 paired ticks. Optional first argument is sessions.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$(getconf PATH):$PATH"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
gcc -std=c11 -Wall -Wextra -Werror -O3 -march=native -fopenmp Tests/pairs80.c -lm -o "$tmp/pairs"
OMP_NUM_THREADS=${OMP_NUM_THREADS:-8} "$tmp/pairs" "$@"
