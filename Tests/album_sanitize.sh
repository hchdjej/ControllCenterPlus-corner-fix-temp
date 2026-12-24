#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$(getconf PATH):$PATH"
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
for f in cadenceSweep80 surface80 visible80 timing80 sparks79 load79 health78 coverage77 capture76 continuity75 background73 info72 corner71 fallback70 continuity69 motion67 spectrum66 bars65 album64 album63 LevelBus AudioDSP R5Signal; do
    cc -std=c11 -O1 -Wall -Wextra -Werror -ITests/Fakes -no-pie -fsanitize=address,undefined -fno-sanitize-recover=all "Tests/$f.c" -lm -o "$temp/$f"
    ASAN_OPTIONS=detect_leaks=0 "$temp/$f"
done
python3 -B Tests/AlbumRoute.py
python3 -B Tests/replay70.py
