"""Verify a Rootless 91 -> 92 upgrade by extraction. No installation or iOS execution."""
import io
from pathlib import Path
import plistlib
import re
import subprocess
import sys
import tarfile
import tempfile

SOURCE = Path(__file__).resolve().parent.parent
LIB = Path('var/jb/Library')
DYLIB = LIB/'MobileSubstrate/DynamicLibraries'
PREFS = LIB/'PreferenceBundles/ControllCenterPlusPrefs.bundle'
MUSIC = LIB/'ControlCenter/Bundles/MusicPlus.bundle'
PROGRAMS = {DYLIB/'ControllCenterPlus.dylib', PREFS/'ControllCenterPlusPrefs'}
INFOS = {PREFS/'Info.plist', MUSIC/'Info.plist'}
DOMAIN = 'com.saoqiang.controllcenter'


def read_deb(deb):
    modes, data = {}, {}
    for option, folder in [('--ctrl-tarfile', Path('DEBIAN')), ('--fsys-tarfile', Path('.'))]:
        raw = subprocess.check_output(['dpkg-deb', option, deb])
        with tarfile.open(fileobj=io.BytesIO(raw), mode='r:') as archive:
            for item in archive:
                rel = Path(item.name)
                assert not rel.is_absolute() and '..' not in rel.parts, rel
                assert item.isfile() or item.isdir(), rel
                assert item.uid == item.gid == 0, rel
                path = folder/rel
                assert path not in modes, path
                modes[path] = (item.isdir(), item.mode)
                if item.isfile():
                    data[path] = archive.extractfile(item).read()
    assert {p for p in data if p.parts[0] == 'DEBIAN'} == {Path('DEBIAN/control')}
    return modes, data


def compare(before, after):
    m1, a = before
    m2, b = after
    assert m1 == m2, 'Paths, file types or permissions changed'
    assert a.keys() == b.keys() and len(a) == 18
    control = Path('DEBIAN/control')
    assert b'Version: 1.2.6-91\n' in a[control]
    assert b'Architecture: iphoneos-arm64\n' in a[control]
    assert b[control] == a[control].replace(b'Version: 1.2.6-91\n', b'Version: 1.2.6-92\n')
    for path in INFOS:
        info = plistlib.loads(a[path])
        assert info['CFBundleVersion'] == '91'
        info['CFBundleVersion'] = '92'
        assert info == plistlib.loads(b[path]), path
    # Account for every delta, including both rebuilt executables. Everything
    # else (icons, settings, filters, audio and MusicPlus) stays byte identical.
    actual = {p for p in a if a[p] != b[p]}
    expected = PROGRAMS | INFOS | {control}
    assert actual == expected, ('Unexpected or missing changes', actual ^ expected)
    assert b[PREFS/'Settings.json'] == (SOURCE/'Prefs/Resources/Settings.json').read_bytes()


def private_files():
    mobile = Path('var/mobile/Library')
    app = mobile/'Application Support/ControllCenter Plus'
    prefs = {
        'ccbMasterEnabled': True, 'ccbCurrentThemeName': 'Ví dụ 92',
        'ccbMountlessEnabled': True, 'ccbDIYIconEnabled': True,
        'ccbGlowEnabled': True, 'ccbGlowStyle': 2, 'ccbConnectivitySplitEnabled': True,
        'ccb2x1_OrientationLockModule': True, 'ccb2x1_AppearanceModule': True,
        'ccbModuleGIFRotationEnabled': True, 'ccbModuleGIFDarkEnabled': True,
        'ccbVideoMasterEnabled': True, 'ccbMusicCornerGIFEnabled': True,
    }
    markers = {}
    ids = ['00000000-0000-4000-8000-%012d' % i for i in range(12)]
    for i, token in enumerate(ids):
        slot = (10, 13)[i//6]
        mode = ('', 'On', 'Off', 'Right', 'RightOn', 'RightOff')[i % 6]
        prefs[f'ccbModuleGIF{slot}RightEnabled'] = slot == 10  # Saved but disabled on 13.
        for field, value in [('Asset', token), ('Scale', 80+5*i), ('X', i-5), ('Y', -i)]:
            prefs[f'ccbModuleGIF{slot}{mode}{field}'] = value
        for name in ('frames', 'frames-compact', 'thumb.png', 'name.txt'):
            markers[app/'ModuleGIF'/token/name] = f'{name} {token}'.encode()
    prefs['ccbMusicCornerGIFAsset'] = ids[0]
    for ext in ('.mpgif', '.mpgif.compact'):
        markers[app/'MusicPlus/GIF'/(ids[0]+ext)] = ext.encode()
    for i in range(15):
        token = ids[i % len(ids)]  # Shared IDs across slots.
        prefs[f'ccbVideo{i:02d}Asset'] = token
        prefs[f'ccbVideo{i:02d}Enabled'] = i % 3 != 1
        for name in ('clip.mp4', 'tile-v86.mp4', 'poster.jpg', 'thumb.jpg', 'info.plist'):
            markers[app/'Backgrounds'/token/name] = f'{token}/{name}'.encode()
    for parent in ('ControllCenter Plus', 'CCPlus'):
        theme = LIB/'Application Support'/parent/prefs['ccbCurrentThemeName']
        for name in ('Bundle/OrientationLockModule.bundle/Lock.ca/main.caml',
                     'diy/Rotation@3x.png', 'CCPlusAssets.plist'):
            markers[theme/name] = (parent+name).encode()
    keys = set(re.findall(r'"(ccb[A-Za-z0-9_]+)"', (SOURCE/'Common/Options.h').read_text()))
    assert not prefs.keys() - keys, prefs.keys() - keys
    for domain, fmt in [(DOMAIN, plistlib.FMT_BINARY), ('con.saoqiang.ccplus', plistlib.FMT_XML)]:
        markers[mobile/'Preferences'/(domain+'.plist')] = plistlib.dumps(prefs, fmt=fmt)
    return markers


def verify(old, new, labels=('91','92')):
    prior, current = read_deb(old), read_deb(new)
    compare(prior, current)
    subprocess.run([sys.executable, '-B', 'Tests/verify_package.py', Path(new).resolve()],
                   cwd=SOURCE, check=True)
    print('PASS Rootless',labels[0],'to',labels[1])
    private = private_files()
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        for rel, data in private.items():
            dest = root/rel
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(data)
            dest.chmod(0o600)
        for deb, (modes, data) in [(old, prior), (new, current), (new, current)]:
            subprocess.run(['dpkg-deb', '-x', deb, root], check=True)
            installed = {p: v for p, v in data.items() if p.parts[0] != 'DEBIAN'}
            assert not private.keys() & installed.keys()
            assert {f.relative_to(root) for f in root.rglob('*') if f.is_file()} == private.keys() | installed.keys()
            for path, blob in {**private, **installed}.items():
                dest = root/path
                assert dest.read_bytes() == blob, path
                assert dest.stat().st_mode & 0o7777 == (0o600 if path in private else modes[path][1]), path
    print('PASS',labels[0],labels[1],'and repeated',labels[1],'extractions preserved',len(private),
          'synthetic private files, including 12 GIF folders, both states and both sides.')


if __name__ == '__main__':
    if not __debug__ or len(sys.argv) != 3:
        raise SystemExit('Usage: python3 Tests/verify_upgrade92.py 91.deb 92.deb (without -O)')
    verify(*sys.argv[1:])
