"""Check package changes and reuse the existing private-data extraction fixture."""
import json, plistlib, sys
from pathlib import Path
import verify_upgrade92 as fixture

def compare(before,after):
    m1,a=before
    m2,b=after
    assert m1==m2 and a.keys()==b.keys() and len(b)==18
    control=Path('DEBIAN/control')
    assert b'Version: 1.2.6-92\n' in a[control]
    assert a[control].replace(b'1.2.6-92',b'1.2.6-93')==b[control]
    for path in fixture.INFOS:
        info=plistlib.loads(a[path])
        assert info['CFBundleVersion']=='92'
        info['CFBundleVersion']='93'
        assert info==plistlib.loads(b[path])
    settings=fixture.PREFS/'Settings.json'
    pages=json.loads(b[settings])
    group=pages['Slider'][-1]
    assert group['title']=='Tùy chỉnh khác'
    toggle=group['rows'].pop()
    assert toggle['title']=='Ẩn Nền Trung Tâm Điều Khiển' and toggle['key']=='ccbHideModuleBackground'
    assert toggle['kind']=='toggle' and toggle['default'] is False
    assert pages==json.loads(a[settings])
    expected=fixture.PROGRAMS|fixture.INFOS|{control,settings,fixture.MUSIC/'MusicPlus'}
    assert {p for p in a if a[p]!=b[p]}==expected
    print("PASS paths, modes, dependencies, original options, icons, filters and both unchanged audio libraries.")

if __name__=='__main__':
    assert __debug__ and len(sys.argv)==3
    fixture.compare=compare
    fixture.verify(*sys.argv[1:],labels=('92','93'))
