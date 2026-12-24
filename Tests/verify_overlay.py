"""Isolated package extraction test, without installing or running iOS binaries."""
from pathlib import Path
import subprocess
import sys
import tempfile

def verify_overlay(deb):
    arch=subprocess.check_output(['dpkg-deb','-f',deb,'Architecture'],text=True).strip()
    assert arch in ('iphoneos-arm64e','iphoneos-arm64')
    with tempfile.TemporaryDirectory() as tmp:
        root=Path(tmp)
        lib=root/('Library' if arch=='iphoneos-arm64e' else 'var/jb/Library')
        markers={}
        for parent in ('ControllCenter Plus','CCPlus'):
            for name in ('Ví dụ 01', 'ExistingTheme'):
                base=lib/'Application Support'/parent/name
                for rel in ('Bundle/AppearanceModule.bundle/StyleMode.ca/main.caml',
                            'Bundle/LowPower.ca/main.caml','Bundle/Mute.ca/main.caml',
                            'Bundle/Mute.ca/assets/g0.png','diy/custom@2x.png',
                            'Assets/custom@3x.png','AppIcon/example.png','Symbols/test.png',
                            'CCPlusAssets.plist'):
                    path=base/rel
                    markers[path]=str(path.relative_to(root)).encode('utf8')
        for idx in range(4):
            ident=f"470FE805-EDE2-42DF-AB23-102EF10525A{idx}.mpart"
            markers[root/"var/mobile/Library/Application Support/ControllCenter Plus/MusicPlus/Buttons"/ident]=ident.encode()
        markers[root/"var/mobile/Library/Application Support/ControllCenter Plus/MusicPlus/Masks/470FE805-EDE2-42DF-AB23-102EF10525A0.png"]=b"mask"
        for ext in (".mpgif",".mpgif.compact",".mpgif.txt",".mpcover"):
            markers[root/("var/mobile/Library/Application Support/ControllCenter Plus/MusicPlus/GIF/470FE805-EDE2-42DF-AB23-102EF10525A0"+ext)]=ext.encode()
        for name in ("clip.mp4","light.mp4","poster.jpg","thumb.jpg","info.plist"):
            markers[root/"var/mobile/Library/Application Support/ControllCenter Plus/MusicPlus/Backgrounds/470FE805-EDE2-42DF-AB23-102EF10525A0"/name]=name.encode()
        for leaf in ("name.txt","frames","thumb.png"):
            markers[root/"var/mobile/Library/Application Support/ControllCenter Plus/ModuleGIF/470FE805-EDE2-42DF-AB23-102EF10525A0"/leaf]=leaf.encode()
        for domain in ('com.saoqiang.controllcenter','con.saoqiang.ccplus'):
            markers[root/'var/mobile/Library/Preferences'/(domain+'.plist')]=domain.encode()
        for path,data in markers.items():
            path.parent.mkdir(parents=True,exist_ok=True)
            path.write_bytes(data)
        def validate():
            for path,data in markers.items():
                assert path.is_file() and path.read_bytes()==data,path
            actual={p for p in (lib/'Application Support').rglob('*') if p.is_file()}
            assert actual=={p for p in markers if p.is_relative_to(lib)}
        validate()
        for _ in range(2):
            subprocess.run(['dpkg-deb','-x',deb,root],check=True)
            validate()
        print('PASS',arch,'two extractions preserved',len(markers),'synthetic theme and preferences files')

if __name__=='__main__':
    for p in sys.argv[1:]:
        verify_overlay(p)
