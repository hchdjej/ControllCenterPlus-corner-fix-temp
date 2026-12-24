#!/usr/bin/env bash
# Compile the two shipping repair methods with simple stand-ins for layers.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
python3 -B - "$tmp" <<'PY'
from pathlib import Path
import sys
dst=Path(sys.argv[1])
for filename,start,end,name in [('MusicPlus/CCPMAlbum.m','- (void)checkActiveLayers {','- (void)syncFlows {','album'),('Common/CCPMTrack.m','- (void)checkVisibleFlows {','- (void)restoreVisibleEffects {','track')]:
 s=Path(filename).read_text()
 x=s.index(start)
 v=s[x:s.index(end,x)].replace('@"ccpm.spectrum.flow"','nil').replace('@"ccpm.seek.flow"','nil')
 (dst/(name+'.inc')).write_text(v)
PY
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O2 -fobjc-runtime=gcc -fblocks -Werror \
 -I"$inc" -I"$tmp" Tests/layers77.m -o "$tmp/test" "$lib" -Wl,-rpath,"$(dirname "$lib")" -lm
"$tmp/test"
