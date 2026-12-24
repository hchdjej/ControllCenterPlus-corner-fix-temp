#!/usr/bin/env bash
# Use the same Linux Objective-C runtime as Tests/corner_lifecycle.sh.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
python3 -B - "$tmp" <<'PY'
from pathlib import Path
import sys
src=Path('MusicPlus/MusicPlus.m').read_text()
methods=src[src.index('- (void)stopCapture96 {'):src.index('- (void)renderCover94 {')]
mock=Path('Tests/corner_lifecycle.m').read_text().split('typedef void (^Timer)')[0]
Path(sys.argv[1],'time.inc').write_text(mock)
Path(sys.argv[1],'methods.inc').write_text(methods.replace('__weak typeof(self)','void *'))
PY
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O1 -fobjc-runtime=gcc -fblocks \
    -Werror -I"$inc" -I"$tmp" -ITests Tests/recording96.m -o "$tmp/test" "$lib" -Wl,-rpath,"$(dirname "$lib")" -lm
"$tmp/test"
