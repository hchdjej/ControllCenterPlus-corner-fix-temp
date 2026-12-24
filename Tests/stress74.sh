#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cc -std=c11 -O3 -Wall -Wextra -Werror Tests/stress74.c -lm -pthread -o "$tmp/stress"
"$tmp/stress" "${1:-1000000000}"
