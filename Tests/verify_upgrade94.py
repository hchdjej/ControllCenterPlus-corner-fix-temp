"""Check the original 93 -> 94 package transition without running iOS code."""
import json,plistlib,sys
from pathlib import Path
import verify_upgrade92 as fixture

def compare(before,after):
    m1,a=before
    m2,b=after
    assert m1==m2 and a.keys()==b.keys() and len(b)==18
    control=Path('DEBIAN/control')
    assert b'Version: 1.2.6-93\n' in a[control]
    assert a[control].replace(b'1.2.6-93',b'1.2.6-94')==b[control]
    for path in fixture.INFOS:
        info=plistlib.loads(a[path])
        assert info['CFBundleVersion']=='93'
        info['CFBundleVersion']='94'
        assert info==plistlib.loads(b[path])
    settings=fixture.PREFS/'Settings.json'
    old,new=json.loads(a[settings]),json.loads(b[settings])
    assert {k for k in old.keys()|new.keys() if old.get(k)!=new.get(k)}=={'MusicLayout','MusicAlbum','MusicMisc'}
    assert new['MusicLayout'][1]['rows'][2]['children'][0]['key']=='ccbMusicCornerGIFAsset'
    assert new['MusicMisc'][0]['rows'][1:]==old['MusicMisc'][0]['rows']
    assert new['MusicMisc'][1]==old['MusicMisc'][1]
    assert new['MusicAlbum'][2]['rows'][1]['values'][2]=='Quỹ đạo 360°'
    assert {k for k in a if a[k]!=b[k]}==fixture.PROGRAMS|fixture.INFOS|{control,settings,fixture.MUSIC/'MusicPlus'}
    print('PASS 93 -> 94 package identity, 18 paths, modes, dependencies, settings delta, filters and unchanged audio libraries')

if __name__=='__main__':
    assert __debug__ and len(sys.argv)==3
    fixture.compare=compare
    fixture.verify(*sys.argv[1:],labels=('93','94'))
