#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$(getconf PATH):$PATH"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
python3 Tests/language84.py
cc -std=c11 -fsanitize=address,undefined -fno-sanitize-recover=all -no-pie -O2 -Wall -Wextra -Werror Tests/quality84.c -lm -o "$tmp/quality"
"$tmp/quality"
bash Tests/gif82.sh
python3 Tests/gif_native83.py
python3 Tests/gif_layer83.py
CAPTURE84=1 bash Tests/live76.sh
bash Tests/music80.sh
