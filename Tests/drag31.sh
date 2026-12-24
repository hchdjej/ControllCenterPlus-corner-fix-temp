#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
cc -std=c11 -O1 -fno-omit-frame-pointer -no-pie -Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=all Tests/drag31.c -lm -o "$temp/drag"
ASAN_OPTIONS=detect_leaks=0 "$temp/drag"
