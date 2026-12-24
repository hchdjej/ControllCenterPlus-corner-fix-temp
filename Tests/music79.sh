#!/usr/bin/env bash
# Run from a Linux host with clang, GCC and GNU libobjc. An optional
# argument gives the path to an extracted source tree of release 78 or 79.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
python3 -B Tests/audio79.py "$tmp/audio.wav"
if [[ -n "${1:-}" ]]; then
    bash Tests/handoff79.sh "$1"
    bash Tests/live76.sh "$tmp/audio.wav" "$1"
fi
bash Tests/handoff79.sh
bash Tests/live76.sh "$tmp/audio.wav"
bash Tests/layers77.sh
export PATH="$(getconf PATH):$PATH"
for name in sparks79 load79; do
    cc -std=c11 -O2 -Wall -Wextra -Werror "Tests/$name.c" -lm -o "$tmp/$name"
    "$tmp/$name"
done
python3 -B Tests/spectrum_meter66.py
python3 -B Tests/endurance74.py "$tmp/audio.wav"
