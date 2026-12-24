#!/usr/bin/env bash
# Run the stack models with ASan and UBSan on a Linux development host.
set -euo pipefail
cd "$(dirname "$0")/.."
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
for t in music_layout music_misc music_expanded music_playback entry58 motion57 connection54 square53 fit50 gate49 edge48 patterns46 glow45 layout interaction recording39 cadence39 dismiss38 slider_theme36 tint34 video_isolation release30 preview29 video_targets video_policy video_swipe video_cadence video_fit video_sharing video_controls video_motion video_route stack stack_motion stack_surface stack_interleave stack_replay stack_sync stack_stress stack_timing; do
    PATH="$(getconf PATH):$PATH" "${CC_FOR_BUILD:-cc}" -std=c11 -Wall -Wextra -Werror -O1 -fno-omit-frame-pointer -no-pie \
        -fsanitize=address,undefined -fno-sanitize-recover=all "Tests/$t.c" -pthread -lm -o "$temp/$t"
    seed=1234; if [[ "$t" == video_motion || "$t" == video_route ]]; then seed=100000; fi
    ASAN_OPTIONS=detect_leaks=0 "$temp/$t" "$seed" 2000000
done
