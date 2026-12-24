"""Compare the supplied 96 and rebuilt 97 Rootless packages."""
import plistlib, sys
from pathlib import Path
import verify_upgrade92 as fixture

def compare(before, after):
    m1, a = before
    m2, b = after
    assert m1 == m2 and a.keys() == b.keys() and len(a) == 18
    control = Path('DEBIAN/control')
    assert b'Version: 1.2.6-96\n' in a[control]
    assert b[control] == a[control].replace(b'1.2.6-96', b'1.2.6-97')
    for path in fixture.INFOS:
        info = plistlib.loads(a[path])
        assert info['CFBundleVersion'] == '96'
        info['CFBundleVersion'] = '97'
        assert info == plistlib.loads(b[path])
    actual = {p for p in a if a[p] != b[p]}
    assert actual == fixture.PROGRAMS | fixture.INFOS | {control, fixture.MUSIC/'MusicPlus'}, actual
    print('PASS paths, permissions, filters, settings, dependencies and audio libraries unchanged')

if __name__ == '__main__':
    assert __debug__ and len(sys.argv) == 3
    fixture.compare = compare
    fixture.verify(*sys.argv[1:], labels=('96','97'))
