"""Verify a 98 to 99 package upgrade without installing a tweak on the host."""
import plistlib
import sys
from pathlib import Path
import verify_upgrade92 as baseline

def compare(before,after):
    modes,a=before
    updated,b=after
    assert modes==updated and a.keys()==b.keys() and len(b)==18
    control=Path('DEBIAN/control')
    assert b'Version: 1.2.6-98\n' in a[control]
    assert b[control]==a[control].replace(b'Version: 1.2.6-98\n',b'Version: 1.2.6-99\n')
    for p in baseline.INFOS:
        info=plistlib.loads(a[p])
        assert info['CFBundleVersion']=='98'
        info['CFBundleVersion']='99'
        assert plistlib.loads(b[p])==info
    delta={p for p in a if a[p]!=b[p]}
    assert delta==baseline.INFOS|{control,baseline.MUSIC/'MusicPlus'},delta
    print('PASS only MusicPlus executable and 3 version files differ. All other payload bytes, paths and modes match 98.')

def sample():
    markers=original()
    for name,blob in list(markers.items()):
        if name.parent.name=='Preferences':
            prefs=plistlib.loads(blob)
            manual=blob.startswith(b'bplist')
            prefs.update(ccbMusicCornerGIFSize=300 if not manual else 100,ccbMusicCornerGIFManual98=manual,
                         ccbMusicCornerGIFPosition95X=139,ccbMusicCornerGIFPosition95Y=40)
            markers[name]=plistlib.dumps(prefs,fmt=plistlib.FMT_BINARY if manual else plistlib.FMT_XML)
    return markers

if __name__=='__main__':
    assert __debug__ and len(sys.argv)==3
    original=baseline.private_files
    baseline.private_files=sample
    baseline.compare=compare
    baseline.verify(*sys.argv[1:],labels=('98','99'))
