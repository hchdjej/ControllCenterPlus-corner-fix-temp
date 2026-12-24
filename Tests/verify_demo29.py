"""Check video format, decode every frame and compare settled Home frames to the start."""
import json,subprocess,sys
from pathlib import Path
import numpy as np
video=Path(sys.argv[1])
stream,=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams','-of','json',video]))['streams']
assert (stream['codec_name'],stream['width'],stream['height'],stream['avg_frame_rate'],stream['nb_frames'])==('h264',860,1864,'60/1','1368')
proc=subprocess.Popen(['ffmpeg','-v','error','-xerror','-i',video,'-vf','scale=216:466','-pix_fmt','rgb24','-f','rawvideo','-'],stdout=subprocess.PIPE)
windows=[(445,457),(1174,1197),(1314,1367)]
diffs=[[] for _ in windows]
for i in range(1368):
    raw=proc.stdout.read(216*466*3)
    frame=np.frombuffer(raw,dtype='uint8').reshape(466,216,3)
    if i==12: base=frame.astype('int16')
    if i in [120,840]: assert np.mean(abs(frame-base))>30
    for j,(a,b) in enumerate(windows):
        if a<=i<=b:diffs[j].append(np.mean(abs(frame-base)))
    if len(sys.argv)>2 and i in (12,120,322,450,540,620,840,980,1180,1260,1300,1340):
        from PIL import Image
        Image.fromarray(frame).save(Path(sys.argv[2])/f'frame{i:04}.png')
assert proc.stdout.read()==b'' and proc.wait()==0
print('PASS H.264 860x1864 60 fps, all 1368 frames decoded, 22.8 s.')
for window,values in zip(windows,diffs):
    print('Settled Home frames',window,'max mean absolute RGB error vs frame 12:',round(float(max(values)),3),'/255')
    assert max(values)<3
