"""Compare Rootless 90 and 91 by extraction without installing."""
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
        assert version=='1.2.6-90'
        allowed={'ControllCenterPlus.dylib'}
        for path in paths(a):
            previous,after=a/path,b/path
            if not previous.is_file():continue
            if path.name=='control':
                assert previous.read_text().replace('Version: '+version,'Version: 1.2.6-91')==after.read_text()
            elif path.name=='Info.plist':
                info=plistlib.loads(previous.read_bytes())
                info['CFBundleVersion']='91'
                assert info==plistlib.loads(after.read_bytes())
            elif path.name=='Settings.json':
                assert previous.read_bytes()==after.read_bytes()
            elif path.name not in allowed:assert previous.read_bytes()==after.read_bytes(),path
        print('PASS',version,'to 91, verified audio, Settings.json, defaults, ID, dependencies, paths and permissions.')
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
        prefs.update({'ccbModuleGIF13OnAsset':tokens[2],'ccbModuleGIF13OffAsset':tokens[3],
            'ccbModuleGIF13OnScale':240,'ccbModuleGIF13OffX':-31,
            'ccbModuleGIFDarkEnabled':True,'ccbCurrentThemeName':'Test',
            'ccbMountlessEnabled':True,'ccb2x1_AppearanceModule':True})
        (domains/'com.saoqiang.controllcenter.plist').write_bytes(plistlib.dumps(prefs))
        prefs.update({'ccbModuleGIF13RightOnAsset':tokens[7],'ccbModuleGIF13RightOffAsset':tokens[6],
            'ccbModuleGIF13RightOnScale':116,'ccbModuleGIF13RightOffX':-5,'ccbModuleGIF13RightEnabled':True})
        prefs.update({'ccbModuleGIFRotationEnabled':True,'ccb2x1_OrientationLockModule':True,
            'ccbModuleGIF10RightEnabled':True,'ccbModuleGIF10RightOnAsset':tokens[0],
            'ccbModuleGIF10RightOffAsset':tokens[1],'ccbModuleGIF10OffAsset':tokens[2],
            'ccbModuleGIF10OnAsset':tokens[3],'ccbModuleGIF10RightOffX':-4})
        (domains/'com.saoqiang.controllcenter.plist').write_bytes(plistlib.dumps(prefs))
        snapshot=lambda:{f:f.read_bytes() for f in (lib/'var/mobile').rglob('*') if f.is_file()}
        original=snapshot()
        for file in [old,new,new]:
            subprocess.run(['dpkg-deb','-x',file,lib],check=True)
            assert original==snapshot()
        print('PASS two v91 extractions preserve ten synthetic private GIF folders and per-target settings.')
if __name__=='__main__':verify(*sys.argv[1:])
