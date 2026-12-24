"""Exercise the production video selection, shutdown and tile cancellation branches.
Use GNU ObjC mocks. Substitute dictionary access for legacy subscripting syntax.
The test does not instantiate UIKit or AVFoundation.
"""
from pathlib import Path
import os, subprocess, tempfile, sys
root=Path(__file__).resolve().parents[1]
def read(name):
    return (root/name).read_text()
def section(s,start,end):
    a=s.index(start)
    return s[a:s.index(end,a)]
def compat(s):
    for d in ('settings','p'):
        for k in ('CCMaster','CCVVideoMaster','CCVolumePreferTile','CCVKey(i,YES)'):
            s=s.replace(f'{d}[{k}]',f'[{d} objectForKey:{k}]')
    return s
store=read('Common/VideoStore.h')
gate=section(store,'#define CCVVideoMaster','static inline NSString *CCVKey')
back=read('Runtime/VideoBackdrop.m')
body=section(back,'    BOOL enabled=CCVPlaybackEnabled(settings);','    if (!events) {')
assert '[surfaces[i] detach]' in section(back,'static void clearAll(void) {','static void schedule(void) {')
assert '[stream stop]' in section(back,'static void clearAll(void) {','static void schedule(void) {')
tiles=section(read('Prefs/VideoImport.m'),'        [waiting removeAllObjects];\n        if (CCVPlaybackEnabled','        nextTile();')
entry=read('Runtime/Entry.m')
assert entry.index('CCVConfigure(next);')<entry.index('if (video) return;')
assert 'hasPrefix:@"ccbVideo"' in entry
assert 'CCVVideoMaster' in read('Prefs/Settings.m')
reset=section(back,'static atomic_uint_fast64_t mediaEpoch;', 'static void prepareAsset(')
inc='#include <stdatomic.h>\n'+reset+compat(gate+'\nstatic void configure(NSDictionary *settings){\n'+body+'}\nstatic void prepareTiles(NSDictionary *p){\n'+tiles+'}\n')
with tempfile.TemporaryDirectory() as name:
    d=Path(name)
    (d/'src').symlink_to(root)
    (d/'master.inc').write_text(inc)
    lib=os.environ.get('OBJC_LIB') or subprocess.check_output(['gcc','-print-file-name=libobjc.so'],text=True).strip()
    h=os.environ.get('OBJC_INCLUDE') or subprocess.check_output(['gcc','-print-file-name=include'],text=True).strip()
    flags=['-fsanitize=address,undefined','-fno-sanitize-recover=all','-no-pie'] if '--sanitize' in sys.argv else []
    subprocess.run([os.environ.get('CC_OBJC','clang'),*flags,'--ld-path=/usr/bin/ld','-std=gnu11','-O1','-fblocks',
        '-fobjc-runtime=gcc','-fconstant-string-class=NSString','-Werror','-I'+name,'-idirafter',h,
        str(root/'Tests/VideoMaster43.m'),lib,'-lm','-o',str(d/'test')],check=True)
    subprocess.run([str(d/'test')],check=True,env={**os.environ,'ASAN_OPTIONS':'detect_leaks=0'})
