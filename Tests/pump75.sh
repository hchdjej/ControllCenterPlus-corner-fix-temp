#!/usr/bin/env bash
# Compare submit: on an intentionally busy display layer. Optional argument
# is a path to an unpacked 74 source tree.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
python3 -B - "$tmp" "${1:-.}" <<'PY'
from pathlib import Path
import sys
src=Path(sys.argv[2],"Common/CCPMFramePump.m").read_text()
s=Path("Tests/background_lifecycle.m").read_text()
runtime=s[:s.index("static id arena")]+s[s.index("void *_NSConcreteStackBlock"):s.index("#define dispatch_after")]
Path(sys.argv[1],"runtime.inc").write_text(runtime)
new="- (void)setDetached:" in src
m=src[src.index('- (void)setDetached:'):src.index('- (BOOL)open:')] if new else ''
m+=src[src.index('- (void)submit:'):src.index('\n@end',src.index('- (void)submit:'))]
Path(sys.argv[1],"pump.inc").write_text('#define NEW %d\n'%new+m.replace('__bridge ',''))
PY
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O1 -fobjc-runtime=gcc -fblocks -Werror \
 -I"$inc" -I"$tmp" -ITests Tests/pump75.m -o "$tmp/test" "$lib" -Wl,-rpath,"$(dirname "$lib")" -lm
"$tmp/test"
