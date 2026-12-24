#!/usr/bin/env bash
# Exercise the actual delta merge method with lightweight GNU Objective-C doubles.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
python3 -B - "$tmp" <<'PY'
from pathlib import Path
import sys
m=Path("MusicPlus/CCPMMetadata.m").read_text()
Path(sys.argv[1],"merge.inc").write_text(m[m.index("static BOOL sameText"):m.index("- (UIImage *)image {")])
PY
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O1 -fobjc-runtime=gcc -fconstant-string-class=NSString \
    -Werror -I"$inc" -I"$tmp" Tests/metadata102.m -o "$tmp/check" "$lib" -Wl,-rpath,"$(dirname "$lib")" -lm
"$tmp/check"
