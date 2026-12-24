"""Compare a v80, v81 or v82 Rootless DEB with v83 without installing either."""
from pathlib import Path
import hashlib,sys,tempfile,subprocess,json,plistlib
def verify(old,new):
    with tempfile.TemporaryDirectory() as folder:
        root=Path(folder)
        a,b=root/'old',root/'new'
        for f,p in ((old,a),(new,b)):
            subprocess.run(['dpkg-deb','-R',f,p],check=True)
        paths=lambda p:{x.relative_to(p):x.stat().st_mode for x in p.rglob('*')}
        assert paths(a)==paths(b)
        version=subprocess.check_output(['dpkg-deb','-f',old,'Version'],text=True).strip()
        assert version in ('1.2.6-80','1.2.6-81','1.2.6-82')
        allowed={'ControllCenterPlus.dylib','ControllCenterPlusPrefs'}
        for path in paths(a):
            previous,after=a/path,b/path
            if not previous.is_file():continue
            if path.name=='control':
                assert previous.read_text().replace('Version: '+version,'Version: 1.2.6-83')==after.read_text()
            elif path.name=='Info.plist':
                info=plistlib.loads(previous.read_bytes())
                info['CFBundleVersion']='83'
                assert info==plistlib.loads(after.read_bytes())
            elif path.name=='Settings.json':
                before=json.loads(previous.read_bytes())
                changed=json.loads(after.read_bytes())
                assert changed==json.loads(Path('Prefs/Resources/Settings.json').read_bytes())
                groups=changed['ModuleGIF']
                if version.endswith('-80'): changed.pop('ModuleGIF')
                assert len(groups)==4
                item=changed['Root'][1]['rows'].pop()
                if version.endswith('-81'): assert before['Root'][1]['rows'].pop(1)==item
                if version.endswith('-82'):
                    assert previous.read_bytes()==after.read_bytes()
                    assert before['Root'][1]['rows'].pop()==item
                assert changed['Root'][1]['rows'][-1]['key']=='Glow'
                assert item['title']=='GIF GIF GIF' and item['key']=='ModuleGIF'
                assert changed==before
            elif path.name=='MusicPlus' and version.endswith('-80'):
                # v81 added the 40 module keys to Common/Options.h in CCRead.
                # Check the exact known original binaries across that boundary.
                assert hashlib.sha256(previous.read_bytes()).hexdigest()=='5404f0619216f63817164ebedc9b35cdd413c46e4018c373bd63c01129e52e1a'
                assert hashlib.sha256(after.read_bytes()).hexdigest()=='7337a647eaf11e86648ab91c5f6902e4d2530bb61cdb11bb60a68dd3167dde09'
            elif path.name not in allowed:assert previous.read_bytes()==after.read_bytes(),path
        print('PASS',version,'to 83, verified MusicPlus, audio, defaults, ID, dependencies, paths and permissions.')
        lib=root/'trial'
        app=lib/'var/mobile/Library/Application Support/ControllCenter Plus'
        domains=lib/'var/mobile/Library/Preferences'
        domains.mkdir(parents=True)
        tokens=['00000000-0000-4000-8000-%012d'%i for i in range(9)]
        prefs={'ccbMasterEnabled':True,'ccbGlowStyle':2,'ccbConnectivitySplitEnabled':True,
               'ccbMusicCornerGIFAsset':tokens[4],'ccbVideo00Asset':tokens[8]}
        for name in ('Connectivity','Flashlight','Brightness','Volume'):
            prefs['ccbModuleGIF'+name+'Enabled']=True
        for i,k in enumerate(tokens):
            p=app/'ModuleGIF'/k
            p.mkdir(parents=True)
            for f in ('name.txt','frames','thumb.png'):(p/f).write_bytes((k+f).encode())
            for name,value in [('Asset',k),('X',-2*i),('Y',i),('Scale',100+5*i)]:
                prefs['ccbModuleGIF'+str(i)+name]=value
        (domains/'com.saoqiang.controllcenter.plist').write_bytes(plistlib.dumps(prefs))
        snapshot=lambda:{f:f.read_bytes() for f in (lib/'var/mobile').rglob('*') if f.is_file()}
        original=snapshot()
        for file in [old,new,new]:
            subprocess.run(['dpkg-deb','-x',file,lib],check=True)
            assert original==snapshot()
        print('PASS two v83 extractions preserve nine synthetic private GIF folders and per-target settings.')
if __name__=='__main__':verify(*sys.argv[1:])
