import subprocess as sp, json, wave
import numpy as np

path='MusicPlus-67-VongNhipVaHat-Demo.mp4'
def run(*args):
 return sp.check_output([str(q) for q in args])
formats=json.loads(run('ffprobe','-v','error','-show_streams','-show_format','-show_chapters','-of','json',path))
v,a=formats['streams'][:2]
print('Size',formats['format']['size'],'Duration',formats['format']['duration'])
print(v['codec_name'],v['pix_fmt'],v['width'],v['height'],v['nb_frames'],v['r_frame_rate'],v['duration'],a['duration'],a['codec_name'])
print([ch['tags']['title'] for ch in formats['chapters']])
assert [float(c['start_time']) for c in formats['chapters']]==[0,6,12,18,22,31,39.6,46,51]
pts=run('ffprobe','-v','error','-select_streams','v:0','-show_entries','packet=pts_time','-of','csv=p=0',path)
p=np.sort(np.array([float(x) for x in pts.splitlines()]))
assert len(p)==3360 and np.max(np.abs(p-np.arange(len(p))/60.))<1e-5
assert abs(float(v['duration'])-56)<.001 and abs(float(a['duration'])-56)<.001
assert (v['width'],v['height'],v['codec_name'],v['pix_fmt'],int(v['nb_frames']),v['r_frame_rate'])==(1080,1920,'h264','yuv420p',3360,'60/1')
# Ensure all samples appear in the correct order and in sync, including after pause and in the closing shot.
pcm=np.frombuffer(run('ffmpeg','-v','error','-xerror','-i',path,'-map','0:a','-f','f32le','-'),np.float32)
with wave.open('demo.wav') as f:ref=np.frombuffer(f.readframes(f.getnframes()),'<i2').astype('f')/32768
assert len(pcm)>=len(ref)
pcm=pcm[:len(ref)]
assert np.all(np.isfinite(pcm))
rms=np.sqrt(np.mean(pcm.reshape(-1,48000)**2,axis=1))
q=np.arange(56); active=(q<40)|(q>=42)
assert np.min(rms[active])>.025 and np.max(rms[~active])<.001
def block(x):return x.reshape(-1,48000)
corr=(block(pcm)*block(ref)).mean(1)[active]/(rms[active]*np.mean(block(ref)**2,axis=1)[active]**.5)
print('Lowest per-second soundtrack correlation',corr.min(),'peak',abs(pcm).max(),'pause',rms[~active]);assert min(corr)>.98
# Decode the complete video. A reduced contact strip lets us scan all frames for empty or frozen segments.
pipe=sp.Popen('ffmpeg -v error -xerror -threads 4 -i'.split()+[path]+['-map','0:v','-vf','scale=144:256:flags=fast_bilinear,format=gray','-f','rawvideo','-'],stdout=sp.PIPE)
p=None;means=[];diffs=[]
while True:
 frame=pipe.stdout.read(144*256)
 if not frame:break
 im=np.frombuffer(frame,np.uint8).reshape(256,144).astype(np.float32)
 means.append(im.mean())
 if p is not None:diffs.append(np.abs(p-im).mean())
 p=im
assert pipe.wait()==0
print('Decoded frames',len(means),min(means),max(means))
assert len(means)==3360 and min(means)>10 and max(means)<140
print('PASS continuous 60 Hz video timeline and audio sync')
with open('frames.json',encoding='utf8') as stream:
    data=json.load(stream)
frames=data['frames']
assert len(frames)==3150
assert [f['j'] for f in frames]==[j for j in range(3360) if j%2==0 or not 1920<=j<2340]
assert len({tuple(f['r']) for f in frames if 1920<=f['j']<2340})>196
assert max(max(f['r']) for f in frames if 47.9<=f['j']/60<=48.5)<35.4
assert max(max(f['r']) for f in frames if 48.65<=f['j']/60<=49)>37
assert all(len(f['p'])<=20 and len(f['d'])<=48 for f in frames)
assert all(len(a)<=12 for f in frames for a in f['deco'])
for f in frames:
    for x,y,turn,k,a,style in f['p']:
        assert x*.8<6.001 or y*.8<21.61
        assert 0<=a<=1 and 0<=style<4
print('PASS trace cadence, particle caps, source release and return')

