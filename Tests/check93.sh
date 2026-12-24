#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$(getconf PATH):$PATH" PYTHONDONTWRITEBYTECODE=1
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cc -std=c11 -O2 -Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=all -no-pie Tests/display93.c -lm -o "$tmp/test"
"$tmp/test"
bash Tests/pump75.sh
bash Tests/spin93.sh
bash Tests/plates93.sh
bash Tests/check92.sh
if [[ $# == 2 ]]; then
    python3 Tests/verify_upgrade93.py "$1" "$2"
    python3 Tests/verify_overlay.py "$2"
fi
