"""Non-installing fixture test for Backgrounds. Requires FFmpeg and dpkg-deb.

Run with an earlier package followed by a new one of the same architecture.
Only extract data archives under a temporary directory. No maintainer script
or Apple framework is run. FFmpeg checks the input fixtures, not the iOS UI.
"""
import hashlib
import json
from pathlib import Path
import plistlib
import subprocess
import sys
import tempfile
from uuid import UUID

def run(*cmd):
    return subprocess.check_output(cmd, text=True).strip()

def digest(path):
    return {p.relative_to(path):hashlib.sha256(p.read_bytes()).digest()
            for p in path.rglob('*') if p.is_file()}

def generate(root, n, size, rate):
    token=str(UUID(int=0xC0DE0000000040008000000000000000 + n)).upper()
    folder=root/token
    folder.mkdir(parents=True)
    ff=['ffmpeg','-nostdin','-v','error','-threads','1','-filter_threads','1']
    video=folder/'clip.mp4'
    run(*ff,'-f','lavfi','-i',f'testsrc2=size={size}:rate={rate}:duration=1',
        '-an','-c:v','libx264','-threads','1','-pix_fmt','yuv420p','-movflags','+faststart', video)
    for name,dim in (('poster',960),('thumb',360)):
        run(*ff,'-i',video,'-frames:v','1','-vf',f'scale={dim}:{dim}:force_original_aspect_ratio=decrease',
            '-threads','1',folder/(name+'.jpg'))
    meta={'title':'Video mẫu '+str(n),'movie':True,'time':float(n)}
    (folder/'info.plist').write_bytes(plistlib.dumps(meta))
    return token

def verify(old,new):
    arch=run('dpkg-deb','-f',new,'Architecture')
    assert arch==run('dpkg-deb','-f',old,'Architecture')
    for deb in (old,new):
        assert run('dpkg-deb','-f',deb,'Package')=='com.saoqiang.controllcenter'
    with tempfile.TemporaryDirectory() as tmp:
        root=Path(tmp)
        run('dpkg-deb','-x',old,root)
        lib=root/'var/mobile/Library'
        prefs=lib/'Preferences/com.saoqiang.controllcenter.plist'
        prefs.parent.mkdir(parents=True,exist_ok=True)
        media=lib/'Application Support/ControllCenter Plus/Backgrounds'
        tokens=[generate(media,0,'432x936',30),generate(media,1,'640x320',24),generate(media,2,'320x640',25)]
        assert len(digest(media))==12
        baseline=digest(media)
        for choice in (1,2,0):
            settings={'ccbMasterEnabled':True, 'ccbVideoVolumePreferTile':choice==2}
            for slot in range(15):
                settings[f'ccbVideo{slot:02d}Enabled']=True
                settings[f'ccbVideo{slot:02d}Asset']=tokens[choice if slot==3 else slot%3]
            # Simulate an upgrade with no saved video master, then reinstall
            # over both explicit settings. Media and unrelated options persist.
            settings['ccbConnectivityLayoutMode']=5
            settings['ccbConnectivityLayoutEnabled']=True
            for enabled in (None,False,True):
                if enabled is not None:
                    settings['ccbVideoMasterEnabled']=enabled
                data=plistlib.dumps(settings,fmt=plistlib.FMT_BINARY)
                prefs.write_bytes(data)
                for _ in range(2):
                    run('dpkg-deb','-x',new,root)
                    assert prefs.read_bytes()==data and digest(media)==baseline
                    state=plistlib.loads(prefs.read_bytes())
                    assert state.get('ccbVideoMasterEnabled') is enabled
                    assert state['ccbConnectivityLayoutMode']==5
                    assert state['ccbVideoVolumePreferTile']==(choice==2)
                    assert state['ccbVideo03Asset']==tokens[choice] and state['ccbVideo00Asset']==tokens[0]
                    for i in range(15):
                        assert (media/state[f'ccbVideo{i:02d}Asset']/'clip.mp4').is_file()
            video=media/tokens[choice]/'clip.mp4'
            desc=json.loads(run('ffprobe','-v','error','-show_streams','-of','json',video))['streams']
            assert len(desc)==1 and desc[0]['codec_name']=='h264' and desc[0]['codec_type']=='video'
            run('ffmpeg','-nostdin','-v','error','-xerror','-threads','1','-i',video,'-f','null','-')
        print('PASS',arch,'15 media selections; horizontal, vertical and shared Volume;',
              '18 extractions, video master absent/OFF/ON, 12 media files intact, 3 silent H.264 fixtures decoded on host')
if __name__=='__main__':
    verify(*sys.argv[1:])
