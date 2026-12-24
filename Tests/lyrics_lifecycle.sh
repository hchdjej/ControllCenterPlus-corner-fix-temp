#!/usr/bin/env bash
# Run the actual lyric request methods with manual completion order.
# Same GNU runtime and compiler as music_transport.sh. No Apple frameworks.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
python3 -B - "$tmp" <<'PY'
from pathlib import Path
import sys
source=Path('MusicPlus/CCPMPlayback.m').read_text()
body=source[source.index('- (void)clearLyrics {'):source.index('- (void)start {')]
# All mock objects stay alive until the end of the current iteration.
body=body.replace('__weak typeof(self)','void *').replace('@autoreleasepool {','{')
Path(sys.argv[1],'lyrics.inc').write_text(body)
PY
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O1 -fobjc-runtime=gcc -fblocks \
    -Werror -I"$inc" -I"$tmp" Tests/lyrics_lifecycle.m -o "$tmp/test" "$lib" -Wl,-rpath,"$(dirname "$lib")" -lm
"$tmp/test"
