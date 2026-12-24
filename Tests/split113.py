"""Replay six generated H.264 sources on the host. No UIKit render timing."""
import concurrent.futures as cf
import subprocess
import tempfile
import time
from pathlib import Path
from threading import Barrier

ff=['ffmpeg','-v','error','-nostdin','-filter_threads','1','-threads','1']
def make(k):
    clip=root/f'{k}.mp4'
    columns=1+k%2
    src='960x540' if k%3 else '540x960'
    width=256*columns
    filters=(f'hue=h={k*43},scale={width}:256:force_original_aspect_ratio=increase,'
             f'crop={width}:256,fps=20,setsar=1')
    subprocess.run([*ff,'-f','lavfi','-i',f'testsrc2=size={src}:rate=30:duration=6',
                    '-vf',filters,'-c:v','libx264','-threads','1','-preset','veryfast','-an',clip],check=True)
    return clip
def decode(clip):
    barrier.wait(timeout=30)
    start=time.monotonic()
    text=subprocess.check_output([*ff,'-i',clip,'-threads','1','-f','framemd5','-'],text=True)
    end=time.monotonic()
    rows=[line.split(',') for line in text.splitlines() if not line.startswith('#')]
    assert len(rows)==120 and all(int(row[2])==n for n,row in enumerate(rows))
    hashes=[row[-1].strip() for row in rows]
    assert all(a!=b for a,b in zip(hashes,hashes[1:]))
    return start,end,hashes
if __name__=='__main__':
    with tempfile.TemporaryDirectory() as path, cf.ThreadPoolExecutor(6) as workers:
        root=Path(path)
        clips=list(workers.map(make,range(6)))
        barrier=Barrier(6)
        results=list(workers.map(decode,clips))
        assert max(t[0] for t in results)<min(t[1] for t in results)
        assert all(len(set(items))==6 for items in zip(*(r[2] for r in results)))
        print('PASS 6 overlapping H.264 decodes, 120 frames per feed, 720 samples, distinct images at each timestamp')
