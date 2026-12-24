"""Check nine old selections against the real packaged menus and the C codec.
Run from the source root with old.deb and new.deb, for the same architecture.
"""
from pathlib import Path
import json, os, subprocess, sys, tempfile

def settings(path):
    arch=subprocess.check_output(["dpkg-deb","-f",path,"Architecture"],text=True).strip()
    assert arch in ("iphoneos-arm64","iphoneos-arm64e")
    with tempfile.TemporaryDirectory() as folder:
        subprocess.run(["dpkg-deb","-x",path,folder],check=True)
        menu,=Path(folder).rglob("Settings.json")
        return arch,json.loads(menu.read_bytes())

def verify(old,new):
    arch,prior=settings(old)
    now,updated=settings(new)
    assert arch==now
    names=prior["GlowStyles"][0]["rows"][0]["values"]
    palette=updated["GlowStyles"][0]["rows"][0]["values"]
    ids=[0,1,2,3,5,6,8]
    assert len(names)==9 and palette==[names[i] for i in ids]
    names[:]=palette
    assert prior==updated, "An unrelated preference changed"
    assert updated==json.loads(Path("Prefs/Resources/Settings.json").read_bytes())
    code=['#include "GlowGeometry.h"', '#include <assert.h>', 'int main(void){']
    for stored in range(9):
        expected=ids.index(stored) if stored in ids else 0
        code.append(f'assert(CCGDecodeStyle({stored})=={expected});')
    for display,stored in enumerate(ids):
        code.append(f'assert(CCGStoredStyle({display})=={stored});')
        code.append(f'assert(CCGDecodeStyle(CCGStoredStyle({display}))=={display});')
    code.append('return 0;}')
    env=dict(os.environ);env['PATH']=os.defpath+':'+env['PATH']
    with tempfile.TemporaryDirectory() as tmp:
        exe=str(Path(tmp)/'test')
        subprocess.run([os.environ.get("CC_FOR_BUILD","cc"),"-std=c11","-ICommon","-x","c","-","-lm","-o",exe],
                       input='\n'.join(code),text=True,check=True,env=env)
        subprocess.run([exe],check=True)
    print("PASS",arch,"9 old selections, 2 fallbacks, 7 read/write round trips, unchanged unrelated menu entries")

if __name__=="__main__":
    verify(*sys.argv[1:])
