#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$(getconf PATH):$PATH"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cc -std=c11 -fsanitize=address,undefined -fno-sanitize-recover=all -no-pie -O2 -Wall -Wextra -Werror Tests/overrides86.c -lm -o "$tmp/overrides"
"$tmp/overrides"
python3 Tests/states86.py
python3 Tests/settings.py
bash Tests/check85.sh
