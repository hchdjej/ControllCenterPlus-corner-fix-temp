"""Compare production MusicPlus helper decisions with the supplied FlexMusic R6 sources and packages.
With no arguments run the self-contained settings and timing checks. Optional arguments:
    path/to/FlexMusic-R6-VI  path/to/FlexMusic-Rootless.deb  path/to/FlexMusic-RootHide.deb
"""
from pathlib import Path
import re, json, ctypes as ct, itertools, subprocess, sys, tempfile, os, random, hashlib
root=Path(__file__).resolve().parents[1]
read=lambda a:(root/a).read_text()
pages=json.loads(read('Prefs/Resources/Settings.json'))
assert pages['MusicPlus'][0]['rows'][3]==dict(kind='page',key='MusicInfo',title='Thông Tin Và Lời Bài Hát',note='Chỉnh Màu Chữ, Cuộn Chữ Và Vị Trí Lời')
groups=pages['MusicInfo']
assert [g['title'] for g in groups]==['Hiển Thị','Màu Thông Tin Bài Hát']
rows=[r for g in groups for r in g['rows']]
names=['ShowLyrics','SongInfoMarqueeEnabled','SongLyricsSwapEnabled','LyricsTextColorEnabled','LyricsTextColorMode','LyricsGradientStartColor','LyricsGradientEndColor']
assert [r['key'] for r in rows]==['ccbMusic'+name for name in names]
assert [r['default'] for r in rows]==[False]*4+[0,'#FFFFDA','#C6A9DC']
assert rows[4]['values']==['Chuyển Màu','Theo Bìa']
panel=read('MusicPlus/MusicPlus.m')
line=read('MusicPlus/CCPMInfoLine.m')
prefs=read('Prefs/Settings.m')
play=read('MusicPlus/CCPMPlayback.m')
meta=read('MusicPlus/CCPMMetadata.m')
for r in rows:
    assert r['key'] in read('Common/Options.h') and '@"'+r['key'][8:]+'"' in panel+line
for state in itertools.product([0,1],repeat=5):
    opt={r['key']:v for r,v in zip(rows,state)}
    shown=[i for i,r in enumerate(rows) if all(opt.get(c['key'],c['default'])==c['equals'] for c in r.get('conditions',[]))]
    want=[0,1,2,3]
    if state[3]:want+=[4] if state[4] else [4,5,6]
    assert shown==want
assert 'arrow.triangle.2.circlepath' not in prefs.split('if ([kind isEqual:@"cornerGIF"])')[1].split('if ([kind isEqual:@"albumMask"])')[0]
assert 'CCPMAddCornerIcon(cell,value)' in prefs and 'loadCornerIcon:' in read('Prefs/CornerIcon.m')
assert 'saveSmallCopy(replacement,header,url)' in read('Prefs/MusicArtImport.m')
assert 'CCPMPreferSmall(_side)' in read('MusicPlus/CCPMCornerView.m')
assert 'FMTextTint' in panel and 'owner->_artRevision!=generation' in panel
assert not any(key in line for key in ('NSTimer','CADisplayLink','imageWithData:'))
assert 'notice' not in line and '_presented && !self.hidden && self.window' in line
assert 'notify_cancel(_bridgeToken)' in play and 'owner->_lyricGeneration!=revision' in play
assert 'if (changed || newApp) [self clearLyrics]' in play and '[_decodeQueue addOperation:_lyricTask]' in play
print('PASS seven keys, 32 settings states, icon/compact asset selection, motion and stale-result guards')
ref=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else None
pattern=r'\[([0-9]{1,4}):([0-5]?[0-9](?:[.:][0-9]{1,3})?)\]'
if ref:
    definitions=(ref/'Prefs/FMPreferenceDefinitions.h').read_text()
    for name,r in zip(names,rows):
        item=next(l for l in definitions.splitlines() if '@"'+name+'"' in l)
        if r['kind']=='color':assert r['default']+'FF' in item
        if r['kind']=='toggle':assert 'NO)' in item
        if r['kind']=='choice':assert '0, 0,' in item
    assert (root/'MusicPlus/FMArtworkMath.h').read_bytes()==(ref/'Module/FMArtworkMath.h').read_bytes()
    assert pattern.replace('\\','\\\\') in (ref/'Common/FMLyrics.m').read_text()
    metaRef=(ref/'Common/FMMetadata.m').read_text()
    extract=lambda s: re.findall(r'@"([^"]+)"',s.split('m.lyrics =')[1].split(';')[0])
    assert extract(meta)==extract(metaRef)
    for key in ['com.binglan.bl23lyricsbridge','@"TrackID",@"Lyrics",@"TS",@"Title",@"Artist"']:
        assert key in metaRef and key in meta
    assert 'com.binglan.bl23lyricsbridge/changed' in play and 'com.binglan.bl23lyricsbridge/changed' in (ref/'Common/FMPlayback.m').read_text()
    print('PASS R6 defaults, artwork math byte comparison, MediaRemote aliases, snapshot fields and notification')
with tempfile.TemporaryDirectory() as tmp:
    tmp=Path(tmp)
    cc=os.environ.get('CC_FOR_BUILD','cc')
    if ref:
        subprocess.run([cc,'-std=c11','-Wall','-Wextra','-Werror','-DWITH_R6','-I'+str(ref/'Common'),'-I'+str(ref/'Module'),'-O2',str(root/'Tests/info72.c'),'-lm','-o',str(tmp/'ref')],check=True)
        subprocess.run([tmp/'ref'],check=True)
    for j,arg in enumerate(sys.argv[2:]):
        deb=Path(arg)
        folder=tmp/str(j)
        subprocess.run(['dpkg-deb','-x',str(deb),folder],check=True)
        arch=subprocess.check_output(['dpkg-deb','-f',str(deb),'Architecture'],text=True).strip()
        base=folder/'var/jb' if arch=='iphoneos-arm64' else folder
        module=(base/'Library/ControlCenter/Bundles/FlexMusic.bundle/FlexMusic').read_bytes()
        config=(base/'Library/PreferenceBundles/FlexMusicPrefs.bundle/FlexMusicPrefs').read_bytes()
        for key in names:
            assert key.encode()+b'\0' in config and key.encode()+b'\0' in module,key
        assert b'com.binglan.bl23lyricsbridge/changed' in module and b'kMRMediaRemoteNowPlayingInfoLyricsData' in module
        print('PASS R6 package',arch,'seven keys and lyric sources, SHA256',hashlib.sha256(deb.read_bytes()).hexdigest())
    so=tmp/'mark.so'
    subprocess.run([cc,'-fPIC','-shared','-O2','-xc','-','-I'+str(root/'MusicPlus'),'-o',str(so),'-lm'],input=b'''
#include "CCPMLyricPolicy.h"
unsigned parse(const char *s,size_t n,uint32_t *ms){return CCPMReadMark(s,n,ms);}
''',check=True)
    mark=ct.CDLL(str(so)).parse
    mark.argtypes=[ct.c_char_p,ct.c_size_t,ct.POINTER(ct.c_uint32)]
    rng=random.Random(72)
    ms=ct.c_uint32()
    valid=0
    for i in range(50000):
        data='['+str(rng.randrange(11000))+':'+str(rng.randrange(70))
        if i%2:data+=rng.choice(['.',':'])+str(rng.randrange(1000)).zfill(rng.randrange(1,5))
        data+=']Tim 💛'
        if i%5==0:data=data[:rng.randrange(len(data)+1)]
        b=data.encode()
        n=mark(b,len(b),ct.byref(ms))
        m=re.match(pattern,data)
        if m:
            expected=int(m[1])*60000+round(float(m[2].replace(':','.'))*1000)
            assert n==m.end() and ms.value==expected
            valid+=1
        else: assert n==0
    print('PASS 50000 R6 timestamp comparisons,',valid,'accepted,',50000-valid,'rejected')
