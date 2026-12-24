"""Verify a 100 to 101 package upgrade without installing a tweak on the host."""
import plistlib, json
import sys
from pathlib import Path
import verify_upgrade92 as baseline

def compare(before,after):
    modes,a=before
    updated,b=after
    assert modes==updated and a.keys()==b.keys() and len(b)==18
    control=Path('DEBIAN/control')
    assert b'Version: 1.2.6-100\n' in a[control]
    assert b[control]==a[control].replace(b'Version: 1.2.6-100\n',b'Version: 1.2.6-101\n')
    for p in baseline.INFOS:
        info=plistlib.loads(a[p])
        assert info['CFBundleVersion']=='100'
        info['CFBundleVersion']='101'
        assert plistlib.loads(b[p])==info
    settings=baseline.PREFS/'Settings.json'
    expected=json.loads(a[settings])
    row=next(r for group in expected['MusicAlbum'] for r in group['rows'] if r['key']=='ccbMusicRhythmBarStyle')
    assert len(row['values'])==10 and row['values'][-1]=='Quỹ đạo kép 360°'
    row['values'].append('Quỹ đạo huyền ảo')
    expected['MusicAlbum'][2]['rows'].insert(2,dict(kind='musicRange',key='ccbMusicMysticGain101',
        title='Độ nảy theo nhạc',default=125,min=50,max=200,step=5,decimals=0,unit='%',
        requires='ccbMusicRhythmParticlesEnabled',
        conditions=[dict(key='ccbMusicRhythmBarStyle',default=0,equals=13)]))
    assert json.loads(b[settings])==expected
    delta={p for p in a if a[p]!=b[p]}
    assert delta==baseline.INFOS|baseline.PROGRAMS|{control,baseline.MUSIC/'MusicPlus',settings},delta
    for program in baseline.PROGRAMS|{baseline.MUSIC/'MusicPlus'}:
        assert b'ccbMusicMysticGain101' not in a[program]
        assert b[program].count(b'ccbMusicMysticGain101')>=2
    print('PASS only new style and slider appended. Same paths, modes, audio modules and resources.')

def sample():
    markers=original()
    for name,blob in list(markers.items()):
        if name.parent.name=='Preferences':
            prefs=plistlib.loads(blob)
            manual=blob.startswith(b'bplist')
            prefs.update(ccbMusicCornerGIFSize=300 if not manual else 100,ccbMusicCornerGIFManual98=manual,
                         ccbMusicRhythmBarStyle=5 if manual else 12,ccbMusicOrbitSeconds=63,ccbMusicOrbitReverse=True,
                         ccbMusicCornerGIFPosition95X=139,ccbMusicCornerGIFPosition95Y=40)
            markers[name]=plistlib.dumps(prefs,fmt=plistlib.FMT_BINARY if manual else plistlib.FMT_XML)
    return markers

if __name__=='__main__':
    assert __debug__ and len(sys.argv)==3
    original=baseline.private_files
    baseline.private_files=sample
    baseline.compare=compare
    baseline.verify(*sys.argv[1:],labels=('100','101'))
