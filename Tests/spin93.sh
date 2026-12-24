#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
python3 - "$tmp" <<'PY'
from pathlib import Path
import sys,re
s=Path('MusicPlus/CCPMAlbum.m').read_text()
s=s[s.index('- (void)syncSpin:'):s.index('- (void)resetSong {')]
s=re.sub(r'@"[^"]*"','NULL',s).replace('@0','0').replace('@(2*M_PI)','(2*M_PI)')
Path(sys.argv[1],'spin93.inc').write_text(s)
PY
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O2 -fobjc-runtime=gcc -Werror -Wno-objc-property-implementation -Wno-objc-property-no-attribute -I"$inc" -I"$tmp" Tests/spin93.m -o "$tmp/test" "$lib" -Wl,-rpath,"$(dirname "$lib")" -lm
"$tmp/test"
