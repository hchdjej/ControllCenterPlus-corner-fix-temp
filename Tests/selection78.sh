#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
python3 -B - "$tmp" <<'PY'
from pathlib import Path
import sys
s=Path('Runtime/GroupAppearance.m').read_text()
s=s[s.index('@interface CCPSelectionStyle'):s.index('static void (*updateSelectionOriginal)')]
assert 'fill.frame=' not in s and 'fill.layer.cornerRadius=' not in s
assert 'host.layer.mask=s.clip' in s
assert 'CCPReleaseAllSelections();' in Path('Runtime/NativeGroup.m').read_text()
# GNU ObjC does not synthesize property ivars on the fragile runtime.
s=s.replace(': NSObject\n@property(nonatomic,weak)',': NSObject { UIView *_host; CALayer *_clip,*_stroke; }\n@property(nonatomic,assign)')
s=s.replace('strong)','retain)').replace('@implementation CCPSelectionStyle','@implementation CCPSelectionStyle\n@synthesize clip=_clip,host=_host,stroke=_stroke;')
s=s.replace('NSHashTable<UIView *>','NSHashTable').replace('@"CCPGroupSelectionClip"','nil').replace('@"CCPGroupSelectionBorder"','nil')
s=s.replace('@"_highlightedBackgroundView"','nil')
(Path(sys.argv[1])/'style.inc').write_text(s)
PY
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O2 -fobjc-runtime=gcc -fblocks -Werror -Wno-objc-missing-super-calls \
 -I"$inc" -I"$tmp" Tests/selection78.m -o "$tmp/test" "$lib" -Wl,-rpath,"$(dirname "$lib")" -lm
"$tmp/test"
