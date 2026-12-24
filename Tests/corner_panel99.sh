#!/usr/bin/env bash
# Run the production panel mounting methods against a UIKit hierarchy double.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
python3 -B - "$tmp" <<'PY'
from pathlib import Path
import sys
src=Path('MusicPlus/MusicPlus.m').read_text()
start=src.index('- (UIView *)cornerCrop99InPanel:')
end=src.index('- (void)mountCorner96:',start)
assert '[self.view insertSubview:_outputs aboveSubview:_cornerCrop99]' in src
assert '[_cornerCrop99 removeFromSuperview]; _cornerCrop99=nil;' in src
Path(sys.argv[1],'mount.inc').write_text(src[start:end])
PY
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O1 -fobjc-runtime=gcc \
    -Werror -I"$inc" -I"$tmp" Tests/corner_panel99.m -o "$tmp/test" "$lib" -Wl,-rpath,"$(dirname "$lib")" -lm
"$tmp/test"
