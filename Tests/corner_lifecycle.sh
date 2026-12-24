#!/usr/bin/env bash
# Optional Linux test with Clang and GNU libobjc. Like music_transport.sh,
# use the production Objective-C methods with synchronous host test doubles.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
python3 -B - "$tmp" <<'PY'
from pathlib import Path
import sys
# Keep the actual single-flight, publication, cache and expiry logic. Replace
# the Foundation collection with a fixed test-only array of block copies.
cache=Path('MusicPlus/CCPMCornerCache98.m').read_text()
cache=cache[cache.index('typedef void'):]
a=cache.index('    static dispatch_once_t once;')
b=cache.index('    if (![selection',a)
cache=cache[:a]+cache[b:]
cache=cache.replace('NSDictionary *','id *').replace('NSMutableArray<CCPMCornerReady98> *','Jobs *')
cache=cache.replace('[NSMutableArray new]','calloc(1,sizeof(Jobs))').replace('pending=nil','pending=NULL')
cache=cache.replace('[pending addObject:[completion copy]]','addJob(pending,completion)')
cache=cache.replace('[jobs addObject:[completion copy]]','addJob(jobs,completion)')
cache=cache.replace('for (CCPMCornerReady98 done in jobs) done(art);','deliver(jobs,art);')
Path(sys.argv[1],'cache.inc').write_text(cache)
s=Path('MusicPlus/CCPMCornerView.m').read_text()
ivars=s.split('@implementation CCPMCornerView {',1)[1].split('}',1)[0]
body=s[s.index('- (void)discard {'):]
body=body.replace('__weak typeof(self)','void *').replace('NSDictionary *','id *')
body=body.replace('NSNotification *','Stub *')
Path(sys.argv[1],'view.inc').write_text('@interface CCPMCornerView : UIImageView {'+ivars+'}\n@end\n@implementation CCPMCornerView\n'+body)
PY
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O1 -fobjc-runtime=gcc -fblocks \
    -Werror -I"$inc" -I"$tmp" Tests/corner_lifecycle.m -o "$tmp/test" "$lib" -Wl,-rpath,"$(dirname "$lib")" -lm
"$tmp/test"
