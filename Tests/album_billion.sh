#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
gcc -std=c11 -O3 -fopenmp -Wall -Wextra -Werror Tests/AlbumBillion.c -o "$tmp/check" -lm
OMP_NUM_THREADS=${OMP_NUM_THREADS:-6} "$tmp/check" "${1:-1000000000}"
