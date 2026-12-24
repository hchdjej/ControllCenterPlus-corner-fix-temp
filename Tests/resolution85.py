"""Compare scaling alone on a deterministic moving test pattern.
FFmpeg's fixed encoder and interpolation are proxies, not AVFoundation or iOS.
"""
import subprocess as sp, re, tempfile
from pathlib import Path
def ff(*args):
    return sp.run(['ffmpeg','-nostdin','-loglevel','info','-filter_threads','1','-filter_complex_threads','1',
                   *map(str,args)],stderr=sp.PIPE,check=True,text=True).stderr
with tempfile.TemporaryDirectory() as tmp:
    root=Path(tmp)
    source=root/'source.mp4'
    ff('-f','lavfi','-i','testsrc2=size=1280x720:rate=20:duration=2','-an','-c:v','libx264','-crf','16','-threads','1',source)
    scores={}
    for w,h in [(448,252),(640,360),(768,432),(960,540),(1280,720)]:
        clip=root/('tile%d.mp4'%w)
        if w==1280:clip=source
        else:ff('-i',source,'-vf',f'scale={w}:{h}:flags=lanczos','-an','-c:v','libx264','-crf','18','-threads','1',clip)
        for a,b in [(228,228),(492,228),(228,492),(744,952)]:
            # Same centered aspect fill as a 76 x 76 or 164 x 76 pt module at 3x.
            fill=f'scale={a}:{b}:force_original_aspect_ratio=increase:flags=bicubic,crop={a}:{b},setsar=1'
            report=ff('-i',source,'-i',clip,'-filter_complex',f'[0:v]{fill}[ref];[1:v]{fill}[test];[test][ref]ssim',
                      '-f','null','-')
            s=float(re.search(r'All:([0-9.]+)',report)[1])
            scores.setdefault((a,b),[]).append(s)
    print('SSIM against a direct scale of the saved clip, 40 synthetic frames at 20 fps, 448 / 640 / 768 / 960 / original 1280 px')
    for target,values in scores.items():
        print(target, values)
        assert values[1]>values[0] and values[2]>values[0] and values[3]>values[2] and values[4]==1.0
