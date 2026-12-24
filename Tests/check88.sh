#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$(getconf PATH):$PATH"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cc -std=c11 -fsanitize=address,undefined -fno-sanitize-recover=all -no-pie -O2 -Wall -Wextra -Werror Tests/geometry88.c -lm -o "$tmp/geometry"
"$tmp/geometry"
python3 Tests/coverage88.py
python3 Tests/right_jobs88.py
bash Tests/check87.sh
