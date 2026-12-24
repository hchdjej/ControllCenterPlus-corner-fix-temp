#!/usr/bin/env python3
"""Single release series. Only --next advances the package, never the build."""
from pathlib import Path
import argparse
import plistlib
import re

ROOT=Path(__file__).resolve().parents[1]
BASE="1.2.6"

def parts(version):
    m=re.fullmatch(re.escape(BASE)+r"(?:-([1-9]\d*))?",version)
    if not m:
        raise ValueError(f"Unexpected version {version!r}")
    return int(m[1] or 0)

def successor(current):
    return BASE+"-"+str(parts(current)+1)

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("--next",action="store_true",help="Prepare the next release after a change")
    args=ap.parse_args()
    control=ROOT/"control"
    info=ROOT/"Prefs/Resources/Info.plist"
    text=control.read_text()
    version=re.search(r"^Version: (\S+)$",text,re.M)[1]
    parts(version)
    pl=plistlib.loads(info.read_bytes())
    if pl['CFBundleShortVersionString']!=BASE or pl['CFBundleVersion']!=(str(parts(version)) if parts(version) else BASE):
        raise ValueError("Version mismatch between Info.plist and control")
    mp_path=ROOT/"MusicPlus/Resources/Info.plist"
    music=plistlib.loads(mp_path.read_bytes())
    if music["CFBundleVersion"]!=pl["CFBundleVersion"] or music["CFBundleShortVersionString"]!=BASE:
        raise ValueError("MusicPlus release out of sync")
    if args.next:
        new=successor(version)
        pl["CFBundleVersion"]=str(parts(new))
        music["CFBundleVersion"]=pl["CFBundleVersion"]
        mp_path.write_bytes(plistlib.dumps(music,sort_keys=False))
        info.write_bytes(plistlib.dumps(pl,sort_keys=False))
        control.write_text(text.replace("Version: "+version+"\n","Version: "+new+"\n"))
        version=new
    print(version)

if __name__=="__main__":
    main()

