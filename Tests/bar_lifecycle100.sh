#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
python3 -B - "$tmp" <<'PY'
from pathlib import Path
import sys
code=Path('MusicPlus/CCPMAlbum.m').read_text()
begin=code.index('- (void)clearBars {')
end=code.index('- (void)displayAt:',begin)
Path(sys.argv[1],'bars.inc').write_text(code[begin:end])
PY
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O1 -fobjc-runtime=gcc \
    -Werror -I"$inc" -I"$tmp" Tests/bar_lifecycle100.m -o "$tmp/test" "$lib" -Wl,-rpath,"$(dirname "$lib")" -lm
"$tmp/test"
