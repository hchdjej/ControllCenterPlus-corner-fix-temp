"""Check 92 vs the 91 source archive. This is a source parity check, not a
screen comparison. No code from the reference archive is executed.
"""
from pathlib import Path
from zipfile import ZipFile
import plistlib,sys
here=Path(__file__).resolve().parent.parent
if len(sys.argv)!=2 or not __debug__:
    raise SystemExit("python3 Tests/parity92.py 91-Rootless-SRC.zip")
scope=('Common/','Runtime/','Audio/','MusicPlus/','Prefs/','layout/','Tools/')
changed={'Common/ModuleGIF.h','Common/ModuleGIF.m','Common/ModuleGIFBudget.h',
    'Runtime/ModuleGIFRuntime.m','Runtime/VideoBackdrop.m','Runtime/Themes.m',
    'Prefs/ModuleGallery.m','Prefs/Settings.m'}
infos={'Prefs/Resources/Info.plist','MusicPlus/Resources/Info.plist'}
def region(src,start,end):
    offset=src.index(start)
    return src[offset:src.index(end,offset)]
with ZipFile(sys.argv[1]) as ref:
    assert b'Version: 1.2.6-91\n' in ref.read('control')
    assert b'Version: 1.2.6-92\n' in (here/'control').read_bytes()
    prior={n for n in ref.namelist() if n.startswith(scope) and not n.endswith('/')}
    current={p.relative_to(here).as_posix() for parent in scope for p in (here/parent).rglob('*')
             if p.is_file() and '__pycache__' not in p.parts}
    assert current==prior|{'Common/VideoResources.h'},current^prior
    for n in prior-changed-infos:assert (here/n).read_bytes()==ref.read(n),n
    for n in infos:
        info=plistlib.loads(ref.read(n))
        info['CFBundleVersion']='92'
        assert info==plistlib.loads((here/n).read_bytes())
    print('PASS',len(prior-changed-infos),'unmodified files including icons, settings, Glow, MusicPlus, audio, animation curves and image import.')
    for file,start,end in [
        ('Common/ModuleGIF.m','- (void)display:(CALayer *)','@end'),
        ('Runtime/ModuleGIFRuntime.m','@interface CCPGIFBinding','static int radio('),
        ('Runtime/ModuleGIFRuntime.m','static CGRect buttonBox(', 'static void requestRefresh('),
        ('Runtime/VideoBackdrop.m','static void renderSample(', '@end'),
        ('Runtime/VideoBackdrop.m','@implementation CCVSurface','@end'),
        ('Runtime/VideoBackdrop.m','static void updateNativeLevel(', 'static void reconcile(void) {'),
        ('Prefs/ModuleGallery.m','@implementation CCPGIFSample','@end'),
        ('Runtime/Themes.m','static UIImage *themePNG(', 'static UIImage *lookupImage(')]:
        assert region(ref.read(file).decode(),start,end)==region((here/file).read_text(),start,end), (file,start)
    print('PASS matching GIF display, layers, glyph positioning, preview, video timing, display surfaces, tint, native meter and PNG decoding.')
