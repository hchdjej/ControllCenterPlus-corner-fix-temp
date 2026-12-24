#!/usr/bin/env bash
# Extract production local sampler and frame consumers. Supply GNU libobjc,
# mock Now Playing objects, a manual clock and optional real mono s16 WAV.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
test_root="${2:-.}"
python3 -B - "$tmp" "${1:-}" "$test_root" <<'PY'
from pathlib import Path
import re,sys,wave
dst=Path(sys.argv[1]);root=Path(sys.argv[3])
s=(root/'MusicPlus/CCPMLocalWave.m').read_text()
# Only replace the platform-specific class lookup, traversal, main window
# and Objective-C message ABI, not the native ownership or sampling logic.
def part(a,b):return s[s.index(a):s.index(b,s.index(a))]
v=part('static Method CCWaveMethod','static id CCWaveFind')
v+=part('@implementation CCPMLocalWave {','- (void)closeController').replace('@implementation CCPMLocalWave {','@interface CCPMLocalWave : Base { @public')
v+='@end\n@implementation CCPMLocalWave\n'+part('- (void)closeController','- (void)dealloc')+part('- (BOOL)available','- (void)discover:')
v+='- (void)discover:(uint64_t)now {_dataClass=supported?[WaveData class]:Nil;}\n'
v+=s[s.index('- (void)startController:'):]
v=v.replace('__weak ','').replace('objc_msgSend','objc_msg_lookup(obj,sel)').replace('NSString *key','const char *key').replace('a[i]','[a objectAtIndex:i]')
v=re.sub(r'@"(?=[A-Za-z])','"',v)
v=v.replace("NSObject.class","[Base class]").replace('__unused NSException','NSException')
(dst/'native.inc').write_text('#define TEST_V78 '+str(int('latestSpectrum78:' in v))+'\n#define TEST_V77 '+str(int('resumeProbeAt:' in v))+'\n'+v)
s=(root/'MusicPlus/CCPMMeter.m').read_text()
(dst/'version.inc').write_text('#define TEST_V84 '+str(int('_captureSince84' in s))+'\n#define TEST_V80 '+str(int('CCPMGrade80' in s))+'\n#define TEST_V79 '+str(int('CCPMObserveMixer79' in s))+'\n')
(dst/'select.inc').write_text(part('- (CGFloat)copyRingLevels:','- (void)dealloc'))
v=part('- (BOOL)refresh {','- (CGFloat)copyLevels:(CGFloat *)levels count:(NSUInteger)count {')
v=v.replace('- (CGFloat)copyLevels:', '- (CGFloat)packetLevels:')
(dst/'packets.inc').write_text(v)
if sys.argv[2]:
 with wave.open(sys.argv[2]) as f:
  assert (f.getnchannels(),f.getframerate(),f.getsampwidth())==(1,24000,2)
  (dst/'samples').write_bytes(f.readframes(min(f.getnframes(),24000*60)))
else:(dst/'samples').write_bytes(b'')
PY
inc="${OBJC_INCLUDE:-$(gcc -print-file-name=include)}"
lib="${OBJC_LIB:-$(gcc -print-file-name=libobjc.so)}"
"${CC_OBJC:-clang}" --ld-path=/usr/bin/ld -std=gnu11 -O2 -fobjc-runtime=gcc -fblocks -Werror \
 -I"$inc" -I"$tmp" -ITests/Fakes Tests/live76.m -o "$tmp/test" "$lib" -Wl,-rpath,"$(dirname "$lib")" -lm
"$tmp/test" < "$tmp/samples"
