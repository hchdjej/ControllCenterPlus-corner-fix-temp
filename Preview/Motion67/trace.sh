#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="$(getconf PATH):$PATH"
cc -Wall -Wextra -Werror -O3 -std=c11 motion.c -lm -o motion
ffmpeg -nostdin -loglevel error -i demo.wav -f s16le - | ./motion
