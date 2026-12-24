#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
for t in video_motion video_route video_targets video_policy video_swipe video_cadence video_fit; do
    PATH="$(getconf PATH):$PATH" "${CC_FOR_BUILD:-cc}" -std=c11 -O3 -pthread -Wall -Wextra -Werror "Tests/$t.c" -lm -o "$temp/$t"
    "$temp/$t" "${1:-1500000000}"
done
