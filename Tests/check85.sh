#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$(getconf PATH):$PATH"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cc -std=c11 -fsanitize=address,undefined -fno-sanitize-recover=all -no-pie -O2 -Wall -Wextra -Werror Tests/media85.c -lm -o "$tmp/media"
"$tmp/media"
python3 Tests/glyphs85.py
python3 Tests/video_jobs44.py
python3 Tests/video_master43.py
python3 Tests/resolution85.py
bash Tests/check84.sh
