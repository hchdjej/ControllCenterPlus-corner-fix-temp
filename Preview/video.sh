#!/usr/bin/env bash
set -euo pipefail
if (( $# < 2 || $# > 3 )); then
  echo 'Usage: bash Preview/video.sh PATH_TO_LUUQUANG OUTPUT.mp4 [SAMPLE_DIR]' >&2
  exit 2
fi
dir=$(cd "$(dirname "$0")" && pwd)
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
cc -O2 -std=c11 "$dir/geometry.c" -lm -o "$temp/geometry"
python3 "$dir/model.py" "$1" "$temp/geometry" > "$temp/layers.json"
node "$dir/video.cjs" "$temp/layers.json" "$2"
if [[ $# == 3 ]]; then node "$dir/video.cjs" "$temp/layers.json" "$3" samples; fi
