#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
cc -std=c11 -O2 -Wall -Wextra -Werror -fno-omit-frame-pointer -no-pie -fsanitize=address,undefined -fno-sanitize-recover=all Tests/volume32.c -lm -o "$temp/visual"
ASAN_OPTIONS=detect_leaks=0 "$temp/visual"
python3 - <<'PY'
from pathlib import Path
s=Path('Runtime/VideoBackdrop.m').read_text()
face=Path('Runtime/VolumeFace.m').read_text()
assert 'CCVVolumePicture(surface.stream!=nil,surface.volumeLive)' in s
assert 's.volumeLive=YES;s.base.contents=nil;' in s
assert '_volumeLive=NO;_base.contents=_volumePoster;' in s
assert 'blendedVolume?.42f' not in s and '[host.layer addSublayer:layer];\n        } else if (wide' not in s
assert face.count('[self.layer addSublayer:')==1 and '[self.layer addSublayer:_amount]' in face
assert '_edge' not in face and 'CCPVolumeEdge' not in face and 'borderWidth' not in face
assert '_amount.frame=fill;_amount.opacity=meter.alpha;' in face
assert 'self.userInteractionEnabled=NO;' in face and 'self.accessibilityElementsHidden=YES;' in face
assert '[face.layer insertSublayer:layer atIndex:0]' in s
assert '[_volumeFace disconnect]' in s and '[_volumeFace removeFromSuperview]' in s
assert 'removeObserver:self forKeyPath:@"outputVolume"' in face
assert 'if (!_expanded)' in face and '[_readout removeFromSuperview]' in face
for f in (face,s):
    for bad in ('setActive:', 'setCategory:', 'setValue:', 'addGestureRecognizer:', 'setOutputVolume:'):
        assert bad not in f
print('PASS source checks for layer order, read-only controls, observer teardown and poster clearing')
PY
