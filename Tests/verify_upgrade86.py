"""Compare the original v83, v84 or v85 Rootless DEB with v86 without installing either."""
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
        assert version in ('1.2.6-83','1.2.6-84','1.2.6-85')
        allowed={'MusicPlus','ControllCenterPlus.dylib','ControllCenterPlusPrefs'}
        for path in paths(a):
            previous,after=a/path,b/path
            if not previous.is_file():continue
            if path.name=='control':
                assert previous.read_text().replace('Version: '+version,'Version: 1.2.6-86')==after.read_text()
            elif path.name=='Info.plist':
                info=plistlib.loads(previous.read_bytes())
                info['CFBundleVersion']='86'
                assert info==plistlib.loads(after.read_bytes())
            elif path.name=='Settings.json':
                oldSettings=json.loads(previous.read_bytes())
                settings=json.loads(after.read_bytes())
                oldGIF=oldSettings.pop('ModuleGIF')
                newGIF=settings.pop('ModuleGIF')
                assert settings==oldSettings
                assert len(newGIF)==51
                oldKids={c['slot']:c['key'] for g in oldGIF for c in g['rows'][0]['children']}
                for i,key in oldKids.items():
                    assert newGIF[i]['rows'][0]['children'][0]['key']==key
                for g in oldGIF[1:]:
                    slot=g['rows'][0]['children'][0]['slot']
                    assert newGIF[slot]['rows'][0]['key']==g['rows'][0]['key']
            elif path.name not in allowed:assert previous.read_bytes()==after.read_bytes(),path
        print('PASS',version,'to 86, verified audio, Settings.json, defaults, ID, dependencies, paths and permissions.')
        lib=root/'trial'
        app=lib/'var/mobile/Library/Application Support/ControllCenter Plus'
        domains=lib/'var/mobile/Library/Preferences'
        domains.mkdir(parents=True)
        tokens=['00000000-0000-4000-8000-%012d'%i for i in range(10)]
        prefs={'ccbMasterEnabled':True,'ccbGlowStyle':2,'ccbConnectivitySplitEnabled':True,
               'ccbMusicCornerGIFAsset':tokens[4],'ccbVideo00Asset':tokens[8]}
        for name in ('Connectivity','Flashlight','Brightness','Volume','QR'):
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
        print('PASS two v86 extractions preserve ten synthetic private GIF folders and per-target settings.')
if __name__=='__main__':verify(*sys.argv[1:])
