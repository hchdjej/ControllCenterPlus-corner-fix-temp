#!/usr/bin/env bash
# GNU Objective-C, Clang, GCC with ASan and UBSan, Python, Pillow, FFmpeg.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$(getconf PATH):$PATH"
python3 -B Tests/switch91.py
python3 -B Tests/loader89.py
# Includes gif_binding85.py and the layered package tests in package91_cases.h.
bash Tests/check88.sh
if [[ $# == 2 ]]; then
    python3 -B Tests/verify_package.py "$2"
    python3 -B Tests/verify_overlay.py "$2"
    python3 -B Tests/verify_upgrade91.py "$1" "$2"
fi
