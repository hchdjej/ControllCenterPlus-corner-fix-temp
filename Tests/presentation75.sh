#!/usr/bin/env bash
# Compile the shipped button handlers with a fake event and a counter
# replacing the MediaRemote client. No commands are sent to a device.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
python3 -B - "$tmp" <<'PY'
from pathlib import Path
import sys
s=Path("MusicPlus/MusicPlus.m").read_text()
code=s[s.index('- (void)cancelTransportTouches'):s.index('- (void)willTransitionToExpandedContentMode:',s.index('- (void)cancelTransportTouches'))]
code+=s[s.index('- (BOOL)allowsTransport:'):s.index('- (void)openSong {')]
assert s.count('[_player togglePlay]')==1 and '[_player togglePlay]' in code
assert 'action:@selector(command:event:) forControlEvents:UIControlEventTouchUpInside' in s
assert s.count(' cancelTransportTouches]')>=5
Path(sys.argv[1],"handlers.inc").write_text(code)
PY
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O1 -fobjc-runtime=gcc -fblocks -Werror \
 -I"$inc" -I"$tmp" Tests/presentation75.m -o "$tmp/test" "$lib" -Wl,-rpath,"$(dirname "$lib")" -lm
"$tmp/test"
