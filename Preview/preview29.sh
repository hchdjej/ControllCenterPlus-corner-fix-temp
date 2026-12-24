#!/usr/bin/env bash
set -euo pipefail
out=${1:-ControllCenterPlus-1.2.6-29-Demo-60fps.mp4}
[[ "$out" = /* ]] || out="$PWD/$out"
cd "$(dirname "$0")/.."
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
cc -O2 -std=c11 -Wall -Wextra -Werror Tests/preview29.c -lm -o "$temp/model"
"$temp/model"
"$temp/model" curve > "$temp/curve"
node Preview/preview29.cjs "$temp/curve" "$out"
python3 Tests/verify_demo29.py "$out"
