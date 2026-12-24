"""C policy replay using decoded artificial videos, independent of iOS."""
from pathlib import Path
import json, subprocess, tempfile
from fractions import Fraction
import concurrent.futures as cf
root=Path(__file__).resolve().parents[1]
def run(*args):
    return subprocess.check_output(args,text=True)
def fixture(i):
    src=Path(temp_dir)/f"{i}.mp4"
    opts=['ffmpeg','-v','error','-nostdin','-filter_threads','1']
    run(*opts,'-f','lavfi','-i','testsrc2=size=640x360:rate=30:duration=2',
        '-vf',f'hue=h={i*5}','-threads','1','-an','-c:v','libx264','-preset','ultrafast',src)
    if i:
        tile=Path(temp_dir)/f"{i}-tile.mp4"
        run(*opts,'-i',src,'-vf','scale=448:252,fps=20','-threads','1','-an','-c:v','libx264','-preset','ultrafast',tile)
        src=tile
    streams=json.loads(run('ffprobe','-v','error','-show_streams','-of','json',src))['streams']
    assert len(streams)==1 and streams[0]['codec_name']=='h264'
    v=streams[0]
    frames=run(*opts,'-threads','1','-i',src,'-threads','1','-f','framemd5','-').splitlines()
    tb=Fraction(next(s.split(':',1)[1].strip() for s in frames if s.startswith('#tb ')))
    data=[s.split(',') for s in frames if s and not s.startswith('#')]
    header=f"{v['width']} {v['height']} {int(Fraction(v['avg_frame_rate']))} {len(data)}\n"
    return header+''.join(f'{float(int(row[2])*tb)} {row[-1].strip()[:16]}\n' for row in data)
if __name__=='__main__':
    with tempfile.TemporaryDirectory() as temp_dir:
        exe=Path(temp_dir)/'replay'
        run('cc','-std=c11','-O2','-Wall','-Wextra','-Werror',root/'Tests/replay31.c','-lm','-o',exe)
        with cf.ThreadPoolExecutor(4) as pool:
            data=''.join(pool.map(fixture,range(64)))
        subprocess.run([exe],input=data,text=True,check=True)
