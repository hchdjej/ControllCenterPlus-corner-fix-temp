"""Extract two trusted builds into a temporary tree with a local theme.
No dpkg database changes, device access, scripts or installation.
Example: python3 Tests/verify_upgrade.py /path/to/theme old.deb new.deb
"""
import hashlib
import plistlib
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

def field(deb,key):
    return subprocess.check_output(["dpkg-deb","-f",deb,key],text=True).strip()

def snapshot(path):
    return {str(f.relative_to(path)):hashlib.sha256(f.read_bytes()).hexdigest()
            for f in path.rglob("*") if f.is_file()}

def verify(theme, old, new):
    arch=field(new,"Architecture")
    assert arch in ("iphoneos-arm64e","iphoneos-arm64")
    assert field(old,"Architecture")==arch
    assert field(new,"Package")==field(old,"Package")=="com.saoqiang.controllcenter"
    theme=Path(theme).resolve()
    assert (theme/"Bundle").is_dir() and not any(f.is_symlink() for f in theme.rglob('*'))
    original=snapshot(theme)
    assert original
    with tempfile.TemporaryDirectory() as tmp:
        root=Path(tmp)
        lib=root/("Library" if arch.endswith("64e") else "var/jb/Library")
        def extract(deb):
            subprocess.run(["dpkg-deb","-x",deb,root],check=True)
        extract(old)
        settings=dict(ccbGlowEnabled=True,ccbGlowStyle=0,ccbGlowThickness=4,ccbMasterEnabled=True, ccbStackEnabled=True,ccbMountlessEnabled=True,
                      ccbStackRow1="OrientationLockModule",ccbStackRow2="MuteModule",
                      ccbStackRow3="ReplayKitModule",ccbCurrentThemeName=theme.name)
        prefs=root/"var/mobile/Library/Preferences/com.saoqiang.controllcenter.plist"
        prefs.parent.mkdir(parents=True,exist_ok=True)
        blob=plistlib.dumps(settings,fmt=plistlib.FMT_BINARY)
        prefs.write_bytes(blob)
        copied=lib/"Application Support"/"ControllCenter Plus"/theme.name
        shutil.copytree(theme,copied)
        icons={f:f.read_bytes() for f in (lib/"PreferenceBundles").rglob("icon*.png")}
        assert len(icons)==3
        for _ in range(2):
            extract(new)
            assert snapshot(copied)==original
            assert prefs.read_bytes()==blob
            assert all(f.read_bytes()==b for f,b in icons.items())
        assert snapshot(theme)==original
    print("PASS",arch,field(old,"Version"),"to",field(new,"Version"),"and repeat extraction,",
          len(original),"theme files byte-identical, 3 preference icons and sample preferences intact")

if __name__=="__main__":
    verify(*sys.argv[1:])
