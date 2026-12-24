#!/usr/bin/env bash
# Optional Linux checks with GNU Objective-C, FFmpeg and 9 sample GIFs.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$(getconf PATH):$PATH"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
for src in gif_playback82 modulegif81; do
    "${CC_FOR_BUILD:-cc}" -fsanitize=address,undefined -fno-sanitize-recover=all -no-pie -Wall -Wextra -Werror -O2 -std=c11 "Tests/$src.c" -lm -o "$work/$src"
    ASAN_OPTIONS=detect_leaks=0 "$work/$src"
done
python3 -B Tests/gif_lifecycle86.py
python3 -B Tests/gif_binding85.py
if [ "$#" -gt 0 ]; then python3 -B Tests/gif_samples81.py "$1"; fi
