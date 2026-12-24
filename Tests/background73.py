"""Check the packaged Music Plus settings and isolated library with host fixtures.
Requires dpkg-deb, ffmpeg and ffprobe. This test never runs Apple frameworks.
It simulates the storage contract, not the AVAssetExportSession encoder.
Usage: python3 -B Tests/background73.py new.deb [path-to-FlexMusic-R6-src]
"""
import hashlib, json, plistlib, re, subprocess, sys, tempfile
from pathlib import Path
from uuid import UUID
root=Path(__file__).resolve().parents[1]
def run(*cmd):
    return subprocess.check_output(cmd,text=True).strip()
def digest(path):
    return {f.relative_to(path):hashlib.sha256(f.read_bytes()).digest() for f in path.rglob('*') if f.is_file()}
def probe(f):
    return json.loads(run('ffprobe','-v','error','-show_streams','-of','json',f))['streams']
ff=['ffmpeg','-nostdin','-v','error','-threads','1','-filter_threads','1']
def media(parent,n,w,h,rate):
    token=str(UUID(int=0xA0123456789A40008000000000000000+n)).upper()
    orig=parent/'Album'/f'{n}.mov';orig.parent.mkdir(exist_ok=True,parents=True)
    run(*ff,'-f','lavfi','-i',f'testsrc2=s={w}x{h}:rate={rate}:duration=1',
        '-f','lavfi','-i','sine=frequency=220:duration=1','-c:v','libx264','-preset','ultrafast',
        '-threads','1','-pix_fmt','yuv420p','-c:a','aac',orig)
    assert {s['codec_type'] for s in probe(orig)}=={'audio','video'}
    stage=parent/'MusicPlus'/'Backgrounds'/('.import-'+token)
    stage.mkdir(parents=True)
    src=orig
    for label,lim,short in [('clip',1280,720),('light',768,432)]:
        ratio=min(1,lim/max(w,h),short/min(w,h))
        if label=='light' and ratio>=1:break
        w=max(2,int(w*ratio/2)*2);h=max(2,int(h*ratio/2)*2)
        out=stage/(label+'.mp4')
        run(*ff,'-i',src,'-map','0:v:0','-an','-vf',f'scale={w}:{h},fps={min(rate,30)}',
            '-c:v','libx264','-threads','1','-preset','ultrafast','-pix_fmt','yuv420p',out)
        v,=probe(out)
        assert (v['width'],v['height'],v['codec_type'],v['r_frame_rate'])==(w,h,'video',f'{min(rate,30)}/1')
        run(*ff,'-xerror','-i',out,'-f','null','-')
        src=out
    assert (stage/'light.mp4').exists()==(n!=3)
    for name,dim in (('poster',1280),('thumb',360)):
        run(*ff,'-i',stage/'clip.mp4','-frames:v','1','-vf',f'scale={dim}:{dim}:force_original_aspect_ratio=decrease',
            '-threads','1',stage/(name+'.jpg'))
        pic,=probe(stage/(name+'.jpg'))
        assert max(pic['width'],pic['height'])<=dim
    meta={'title':'Mẫu '+str(n)+'.mp4','movie':True,'time':float(n)}
    (stage/'info.plist').write_bytes(plistlib.dumps(meta))
    return stage.rename(stage.parent/token)
def main(pkg,reference=None):
    if reference:
        mod=Path(reference)/'Module'
        fm=(mod/'FlexMusic.m').read_text()
        bg=''.join(f.read_text() for f in mod.glob('*Background*.m'))
        assert re.search(r'BOOL idle = !_playback.title.length && !_playback.artist.length && !_playback.album.length &&\s+!_playback.artwork && !_playback.playing && _playback.duration <= .1;',fm)
        assert 'showForPlayback:!idle visible:_active' in fm and '(_hideWhenPlaying && playing)' in bg
        print('PASS supplied R6 idle expression, visibility call and hide predicate')
    with tempfile.TemporaryDirectory() as t:
        extracted=Path(t)
        unpack=lambda:run('dpkg-deb','-x',pkg,extracted)
        unpack()
        f,=extracted.rglob('ControllCenterPlusPrefs.bundle/Settings.json')
        assert f.read_bytes()==(root/'Prefs/Resources/Settings.json').read_bytes()
        cfg=json.loads(f.read_bytes())
        entry=cfg['MusicPlus'][0]['rows'][4]
        assert (entry['title'],entry['note'])==('Video Nền Music Plus','Chọn Ảnh Hoặc Video')
        group,=cfg[entry['key']]
        assert group['title']=='Video Nền'
        enable,hide=group['rows'];item,=enable['children']
        assert (enable['title'],hide['title'],item['title'])==('Tuỳ Chỉnh Nền','Ẩn Nền Khi Có Bài Hát','Chọn Hình Nền')
        assert enable['default'] is False and hide['default'] is False and item['default']==''
        assert item['kind']=='musicBackground' and 'requires' not in hide
        gallery=(root/'Prefs/VideoGallery.m').read_text()
        for a in ['@"Thêm"','@[@"Xem Trước",@"Đổi Tên",@"Xoá"]','PHPickerFilter.imagesFilter','PHPickerFilter.videosFilter',
                  'initForMusicPlus','CCPMediaDirectory(music,token)','[p removeObjectForKey:CCPMBGAsset]']:
            assert a in gallery
        print('PASS packaged fifth row, labels, defaults, gallery actions and independent hide switch')
        parent=extracted/'var/mobile/Library/Application Support/ControllCenter Plus'
        folders=[media(parent,n,*spec) for n,spec in enumerate([(1920,1080,60),(1080,1920,30),(1024,1024,24),(480,270,15)])]
        photos=folders[0].parent/str(UUID(int=214)).upper();photos.mkdir()
        for name in ('poster.jpg','thumb.jpg'):(photos/name).write_bytes((folders[2]/name).read_bytes())
        (photos/'info.plist').write_bytes(plistlib.dumps(dict(title='Ảnh.jpg',movie=False,time=4.)))
        chosen=folders[0];same=parent/'Backgrounds'/chosen.name;same.mkdir(parents=True)
        (same/'poster.jpg').write_bytes((chosen/'poster.jpg').read_bytes())
        old=digest(parent/'Backgrounds');album=digest(parent/'Album')
        prefs={item['key']:chosen.name,'ccbVideo00Asset':chosen.name}
        before=digest(parent);unpack();unpack();assert before==digest(parent)
        file=chosen/'info.plist';meta=plistlib.loads(file.read_bytes());meta['title']='Mây tím.mp4'
        file.write_bytes(plistlib.dumps(meta));assert prefs[item['key']]==chosen.name
        trash=chosen.rename(chosen.with_name('.delete-'+chosen.name));trash.rename(chosen)
        assert (chosen/'clip.mp4').is_file()
        trash=chosen.rename(chosen.with_name('.delete-'+chosen.name));del prefs[item['key']]
        for f in trash.iterdir():f.unlink()
        trash.rmdir()
        assert not chosen.exists() and prefs['ccbVideo00Asset']==same.name
        assert old==digest(parent/'Backgrounds') and album==digest(parent/'Album')
        print('PASS host media model: four inputs with audio, seven silent streams decoded, one photo, two package overlays, rename, rollback, delete, shared UUID isolation')
if __name__=='__main__':main(*sys.argv[1:])
