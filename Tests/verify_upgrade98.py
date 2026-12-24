"""Check the 97 to 98 package and re-extract over real-shaped, synthetic preferences."""
import json, plistlib, sys
from pathlib import Path
import verify_upgrade92 as fixture

def compare(before,after):
    m1,a=before
    m2,b=after
    assert m1==m2 and a.keys()==b.keys() and len(b)==18
    control=Path('DEBIAN/control')
    assert b'Version: 1.2.6-97\n' in a[control]
    assert a[control].replace(b'1.2.6-97',b'1.2.6-98')==b[control]
    for path in fixture.INFOS:
        info=plistlib.loads(a[path])
        assert info['CFBundleVersion']=='97'
        info['CFBundleVersion']='98'
        assert info==plistlib.loads(b[path])
    settings=fixture.PREFS/'Settings.json'
    old,new=json.loads(a[settings]),json.loads(b[settings])
    rows=new['MusicLayout'][1]['rows']
    manual=rows.pop()
    assert manual['key']=='ccbMusicCornerGIFManual98' and manual['default'] is False
    assert manual['requires']==rows[-1]['key']=='ccbMusicCornerGIFEnabled'
    rows[-1]['children'].extend(manual['children'])
    assert old==new
    assert {k for k in a if a[k]!=b[k]}==fixture.PROGRAMS|fixture.INFOS|{control,settings,fixture.MUSIC/'MusicPlus'}
    print('PASS 18 paths, owners, modes, filters, dependencies, existing settings and both unchanged audio binaries')

def sample():
    markers=original()
    for name,blob in list(markers.items()):
        if name.parent.name=='Preferences':
            values=plistlib.loads(blob)
            values.update(ccbMusicCornerGIFSize=100,ccbMusicCornerGIFPosition95X=139,ccbMusicCornerGIFPosition95Y=40)
            markers[name]=plistlib.dumps(values,fmt=plistlib.FMT_BINARY if blob.startswith(b'bplist') else plistlib.FMT_XML)
    return markers

if __name__=='__main__':
    assert __debug__ and len(sys.argv)==3
    original=fixture.private_files
    fixture.private_files=sample
    fixture.compare=compare
    fixture.verify(*sys.argv[1:],labels=('97','98'))
