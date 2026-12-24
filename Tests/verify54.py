"""Compare a v53 package with its v54 replacement, without installing either."""
from pathlib import Path
import sys, subprocess, tempfile, plistlib
from verify_dial_upgrade52 import package

def load(file):
    with tempfile.TemporaryDirectory() as d:
        subprocess.run(['dpkg-deb','-x',file,d],check=True)
        base=Path(d)
        executable,=base.rglob('ControllCenterPlusPrefs')
        tweak,=base.rglob('ControllCenterPlus.dylib')
        info=plistlib.loads((executable.parent/'Info.plist').read_bytes())
        for key in ('CFBundleShortVersionString','CFBundleVersion'):
            info.pop(key,None)
        files={str(p.relative_to(base)):p.read_bytes() for p in base.rglob('*')
               if p.is_file() and p!=tweak and p.name!='Info.plist'}
        return info,files,tweak.read_bytes()
def check(old,new):
    meta,options=package(old)
    assert (meta,options)==package(new)
    a,prior,original=load(old)
    b,current,rebuilt=load(new)
    assert a==b and prior==current and original!=rebuilt
    for k in [b'CCUIConnectivityModuleViewController',b'CCUIConnectivityAirDropViewController',
              b'CCPPressTracker',b'CCPSplitMotion',b'CCPExpandedFace',b'CCPCompactPress',
              b'CCUIContinuousSliderView',b'ControllCenterPlusWideTrack']:
        assert k in original and k in rebuilt,k
    for k in [b'cancelObservation',b'gestureRecognizer:shouldReceiveTouch:',b'setObservingCompact:']:
        assert k in rebuilt,k
    print('PASS',meta[1],len(current),'byte-identical files incl. prefs binary, settings, icons and filters. Bundle properties except versions unchanged. Tweak updated.')
if __name__=='__main__':
    check(*sys.argv[1:])
