#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
gcc -std=c11 -O3 -Wall -Wextra -Werror -fopenmp Tests/stream70.c -o "$tmp/stream" -lm
OMP_NUM_THREADS=${OMP_NUM_THREADS:-6} "$tmp/stream" "${1:-1000000}"
