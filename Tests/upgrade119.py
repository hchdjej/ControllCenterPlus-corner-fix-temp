"""Check the 118 -> 119 rootless transition and reinstall without running iOS."""
import sys, subprocess, plistlib, tempfile
from pathlib import Path
from verify_upgrade92 import read_deb,private_files,INFOS,DYLIB,PREFS,MUSIC
if not __debug__ or len(sys.argv)!=3:
    raise SystemExit('python3 -B Tests/upgrade119.py 118.deb 119.deb')
old,new=sys.argv[1:]
m,a=read_deb(old)
n,b=read_deb(new)
assert m==n and a.keys()==b.keys() and len(a)==18
c=Path('DEBIAN/control')
assert b'Architecture: iphoneos-arm64\n' in a[c] and b'Version: 1.2.6-118\n' in a[c]
assert b[c]==a[c].replace(b'1.2.6-118',b'1.2.6-119')
for path in INFOS:
    info=plistlib.loads(a[path])
    assert info['CFBundleVersion']=='118'
    info['CFBundleVersion']='119'
    assert info==plistlib.loads(b[path])
changed={p for p in a if a[p]!=b[p]}
binaries={DYLIB/'ControllCenterPlus.dylib', DYLIB/'CCPMMixer.dylib', DYLIB/'CCPMRemote.dylib',
          MUSIC/'MusicPlus', PREFS/'ControllCenterPlusPrefs'}
assert changed == INFOS | {c} | binaries, changed
print('PASS 118 -> 119 paths, permissions, metadata, dependencies, settings and assets')
markers=private_files()
mobile=Path('var/mobile/Library')
app=mobile/'Application Support/ControllCenter Plus'
for key in list(markers):
    if key.suffix=='.plist' and key.parent==mobile/'Preferences':
        values=plistlib.loads(markers[key])
        values.update(ccbSliderSquareEnabled=True,ccbHideModuleBackground=True,ccbSliderPercentEnabled=True,
                      ccbSliderCustomIDEnabled=True,ccbSliderCustomID="saoqiang",ccbVideoSplitEnabled=True,ccbConnectivitySizeWiFi=-1,ccbConnectivitySizeBluetooth=0,
                      ccbVideo57System='com.apple.example.TestModule',ccbModuleGIF63System='CCVPN')
        for slot in [0,1,2,3,*range(51,58)]:
            token='00000000-0000-4000-8000-%012d'%slot
            values['ccbVideo%02dAsset'%slot]=token
            if slot<4: values['ccbVideo%02dEnabled'%slot]=True
            for name in ['connection-square-v113.mp4','connection-wide-v113.mp4','clip.mp4','info.plist','poster.jpg']:
                markers[app/'Backgrounds'/token/name]=(token+name).encode()
        markers[key]=plistlib.dumps(values,fmt=plistlib.FMT_BINARY if markers[key].startswith(b'bplist') else plistlib.FMT_XML)
with tempfile.TemporaryDirectory() as tmp:
    root=Path(tmp)
    for name,data in markers.items():
        path=root/name
        path.parent.mkdir(parents=True,exist_ok=True)
        path.write_bytes(data)
        path.chmod(0o600)
    for deb,files in [(old,a),(new,b),(new,b)]:
        subprocess.run(['dpkg-deb','-x',deb,tmp],check=True)
        expected={p:v for p,v in files.items() if p!=c}
        assert not expected.keys()&markers.keys()
        assert {p.relative_to(root) for p in root.rglob('*') if p.is_file()}==expected.keys()|markers.keys()
        for path,data in {**markers,**expected}.items():
            assert (root/path).read_bytes()==data and (root/path).stat().st_mode&0o7777==(0o600 if path in markers else m[path][1])
print('PASS 118 -> 119 -> 119 preserved',len(markers),'synthetic private files, shared video, split caches, GIF and themes')
