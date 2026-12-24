#!/usr/bin/env bash
set -euo pipefail
if [[ $# != 2 ]]; then echo 'Usage: bash Preview/demo.sh PATH_TO_LUUQUANG OUTPUT.mp4' >&2; exit 2; fi
root="$(cd "$(dirname "$0")" && pwd)"
temp="$(mktemp -d)"
trap 'rm -rf -- "$temp"' EXIT
cc -std=c11 -O2 "$root/geometry.c" -lm -o "$temp/geometry"
python3 "$root/model.py" "$1" "$temp/geometry" > "$temp/layers.json"
node "$root/render.cjs" "$temp/layers.json" "$2"
