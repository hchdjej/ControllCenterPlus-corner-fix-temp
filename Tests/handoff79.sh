#!/usr/bin/env bash
# Compile the shipping synchronization/attachment methods with a manual clock.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
python3 -B - "$tmp" "${1:-.}" <<'PY'
from pathlib import Path
import sys
s=Path(sys.argv[2],"MusicPlus/CCPMAlbum.m").read_text()
def part(start,end):
    i=s.index(start)
    return s[i:s.index(end,i)]
code=part('- (void)listen:(BOOL)active {','- (void)applyScale:')+part('- (void)synchronize {','- (void)beginPanelResize {')
# Active path only. The UIKit animation branches for a paused player are
# outside this test. Check the complete active path and initial render.
pulse=part('- (void)setPlaybackActive:(BOOL)active settle:(BOOL)settle artwork:(UIView *)artwork {','- (void)renderParticles:')
pulse=pulse[:pulse.index('    if (_paused) {')]+pulse[pulse.index('    _paused = paused;'):pulse.index('    if (paused) {')]+'    [CATransaction commit];\n}\n'
Path(sys.argv[1],"pulse.inc").write_text(pulse)
if 'resetSong {' in s:
    code+=part('- (void)resetSong {','- (void)progress:')
move=s[s.rindex('- (void)didMoveToWindow {'):s.rindex('- (void)dealloc {')]
# Deliver the captured ticket explicitly, including stale callbacks. Keep
# the production comparisons and teardown inside the deferred method.
block=move[move.index('            CCPMAlbum *v=weakSelf;'):move.index('        });')]
move=move[:move.index('        __weak typeof(self) weakSelf=')]+'        queued=ticket; graceMs=CCPMMoveGraceMS(_recording,_resizingPanel);\n'+move[move.index('        });')+len('        });'):]
code+=move+'- (void)fire:(NSUInteger)ticket { CCPMAlbum *weakSelf=self;\n'+block+'}\n'
Path(sys.argv[1],"handoff.inc").write_text('#define RELEASE103 '+str(int('CCPMFitInk103' in s))+'\n#define RELEASE80 '+str(int('CCPMRefill80' in s))+'\n#define RELEASE79 '+str(int('_detachedAt' in code))+'\n'+code)
PY
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O2 -fobjc-runtime=gcc -fblocks -Werror \
 -I"$inc" -I"$tmp" Tests/handoff79.m -o "$tmp/test" "$lib" -Wl,-rpath,"$(dirname "$lib")" -lm
"$tmp/test"
