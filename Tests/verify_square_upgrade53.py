"""Inspect both packages without installing either of them."""
from pathlib import Path
import json, sys, subprocess, tempfile
from verify_dial_upgrade52 import package

def verify(previous,current):
    old,prior=package(previous)
    new,now=package(current)
    assert old==new and prior==now==json.loads(Path('Prefs/Resources/Settings.json').read_bytes())
    assert [r['key'] for r in now['Slider'][0]['rows']]==[
        'ccbSliderLandscapeEnabled','ccbSliderSquareEnabled','ccbSliderLandscapeMode']
    assert now['Slider'][0]['rows'][-1]['values']==['Mở dọc','Mở ngang']
    with tempfile.TemporaryDirectory() as tmp:
        root=Path(tmp)
        for path,legacy in ((previous,True),(current,False)):
            subprocess.run(['dpkg-deb','-x',path,root],check=True)
            prefs,=root.rglob('ControllCenterPlusPrefs')
            tweak,=root.rglob('ControllCenterPlus.dylib')
            ui,live=prefs.read_bytes(),tweak.read_bytes()
            for text in ('Vuốt dọc để chỉnh mức.', 'Nhấn giữ để mở rộng.'):
                assert (text.encode('utf-16le') in ui or text.encode() in ui)==legacy
            assert (b'dialExample' in ui)==legacy
            for marker in (b'CCPLevelDial',b'CCPDialPop',b'CCPDialFeedback',b'#FFD164',b'#68DCFF'):
                assert (marker in live)==legacy
            for key in (b'ccbSliderSquareEnabled', b'ccbSliderLandscapeMode', b'ccbSliderLandscapeEnabled'):
                assert key in live and key in ui
            assert b'CCUIContinuousSliderView' in live and b'ControllCenterPlusWideTrack' in live
    print('PASS',new[1],'identical menu, defaults, dependencies, filters and static assets. Removed colored dials, preview, instructions and HUD. Both long-press modes retained.')

if __name__=='__main__':
    verify(*sys.argv[1:])
