#!/usr/bin/env bash
# Extract the shipping lifecycle code. Only AVFoundation, UIKit and file
# access are replaced by test doubles, with manually delayed completions.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
python3 -B - "$tmp" <<'PY'
from pathlib import Path
import sys
s=Path("MusicPlus/CCPMBackgroundView.m").read_text()
def part(a,b):return s[s.index(a):s.index(b,s.index(a))]
v=part('@implementation CCPMBackgroundView {','- (instancetype)initWithFrame:').replace('@implementation','@interface').replace('CCPMBackgroundView {','CCPMBackgroundView : Stub { @public')
v+='@end\n@implementation CCPMBackgroundView\n'
v+='- (void)installSurface { _surface=[Stub new]; }\n'
v+=part('- (void)display:' , '- (void)dealloc')
v+=part('- (void)configureToken:', '- (void)loadBackgroundForToken:')
v+='''- (void)loadBackgroundForToken:(id)token {
 if(_loading || _failed || !token)return;
 _loading=YES; NSUInteger rev=++_request;id pixels=token;
 id full=token==picture?nil:standard,light=token==picture?nil:small;
 void *weakSelf=self; later(^{
'''
v+=part('CCPMBackgroundView *v=weakSelf;\n                if (!v || rev','            });').replace('[UIImage imageWithCGImage:(__bridge CGImageRef)pixels]','pixels')
v+='});}\n'+part('- (void)deferRetry','    if (!_videoQueue)')
v+='''    assert(!running); starts++;running++;
    _pump=[Stub new];_pump.url=url;_pump.position=_position;
    Stub *pump=_pump;void *weakSelf=self;
    later(^{ BOOL ok=valid;
'''
v+=part('CCPMBackgroundView *v=weakSelf;\n        if (!v || !v->_active || v->_pump', '    }];\n}\n- (void)synchronize')
v+='});}\n'+part('- (void)synchronize {','- (void)environment:')+'@end\n'
Path(sys.argv[1],"life.inc").write_text(v.replace('__weak typeof(self)','void *'))
PY
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O1 -fobjc-runtime=gcc -fblocks -Werror \
 -I"$inc" -I"$tmp" Tests/background_lifecycle.m -o "$tmp/test" "$lib" -Wl,-rpath,"$(dirname "$lib")" -lm
"$tmp/test"
