#!/usr/bin/env bash
# Linux-only runtime doubles. CC and Clang must both select host linkers.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$(getconf PATH):$PATH" PYTHONDONTWRITEBYTECODE=1
inc="${OBJC_GCC_DIR:-$(dirname "$(gcc -print-libgcc-file-name)")}"
export OBJC_INCLUDE="${OBJC_INCLUDE:-$inc/include}" OBJC_LIB="${OBJC_LIB:-$inc/libobjc.a}"
bash Tests/objc117.sh
python3 -B Tests/slider119.py
python3 -B Tests/gif119.py
python3 -B Tests/loader92.py
