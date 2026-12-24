#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PYTHONDONTWRITEBYTECODE=1
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
for name in release95 release94 bars65; do
    "${CC_FOR_BUILD:-cc}" -std=c11 -Wall -Wextra -Werror -O2 -no-pie -fsanitize=address,undefined -fno-sanitize-recover=all "Tests/$name.c" -lm -o "$tmp/$name"
    "$tmp/$name"
done
python3 -B Tests/language84.py
python3 -B Tests/corner71.py
if [[ $# == 2 ]]; then
    python3 -B Tests/verify_upgrade95.py "$1" "$2"
    python3 -B Tests/verify_overlay.py "$2"
fi
