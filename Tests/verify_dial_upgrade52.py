"""Compare the menus and package identities of a 51/52 pair. No install."""
from pathlib import Path
import json, subprocess, sys, tempfile, plistlib

def package(path):
    def field(key):
        return subprocess.check_output(['dpkg-deb','-f',path,key],text=True).strip()
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(['dpkg-deb','-x',path,tmp],check=True)
        root=Path(tmp)
        settings,=root.rglob('Settings.json')
        info=plistlib.loads((settings.parent/'Info.plist').read_bytes())
        static={str(f.relative_to(root)):f.read_bytes() for f in root.rglob('*')
                if f.is_file() and f.name not in ('Info.plist','Settings.json',info['CFBundleExecutable']) and f.suffix!='.dylib'}
        return (field('Package'),field('Architecture'),field('Depends'),info['CFBundleIdentifier'],static),json.loads(settings.read_bytes())

def verify(old,new):
    before,prior=package(old)
    after,now=package(new)
    assert before==after
    assert now==json.loads(Path('Prefs/Resources/Settings.json').read_text())
    compact,=prior['Slider'][0]['rows']
    hold,=compact.pop('children')
    rows=now['Slider'][0]['rows']
    assert rows==[compact,dict(kind='toggle',key='ccbSliderSquareEnabled',title='Âm Lượng Độ Sáng 1x1',default=False),hold]
    prior['Slider'][0]['rows']=rows
    for cfg in (now,prior):
        row,=[item for item in cfg['Root'][1]['rows'] if item['key']=='Slider']
        row.pop('note')
    assert prior==now
    print('PASS',before[1],'identity, dependencies, filter and static resources unchanged. All 51 menu entries and defaults retained.')

if __name__=='__main__':
    verify(*sys.argv[1:])
