#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
cc -std=c11 -O3 -march=native -Wall -Wextra -Werror -pthread Tests/video_isolation.c -lm -o "$temp/isolation"
sha256sum Tests/video_isolation.c Tests/power39.h Common/{PowerSync,VolumeDismiss,VideoTint}.h Common/Video{Policy,Geometry,Transition,Motion,Presentation,Layout,Plan}.h
time "$temp/isolation" 1000000000
