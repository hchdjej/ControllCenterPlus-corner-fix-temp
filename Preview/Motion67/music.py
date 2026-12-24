from pathlib import Path
import subprocess as sp, numpy as np, wave,json
from scipy.signal import butter,sosfilt
sr=48000; dur=168
rng=np.random.default_rng(5378)
a=np.zeros(sr*dur)
lead=np.zeros_like(a)
src=Path('../Album63/sound.py').read_text()
exec(src[src.index('def note'):src.index('for b in range(26)')])
def arrange(song):
 global a,lead
 a.fill(0);lead.fill(0)
 for b in (range(62) if song else range(64)):
  t=2*b
  q=[[54,57,61,64,68],[50,54,57,61,64],[57,61,64,68,71],[52,56,59,62,66]][b%4]
  if song:q=[[50,54,57,61,64],[52,56,59,64,68],[49,52,56,59,64],[54,57,61,64,68]][b%4]
  for v in q:
   note(t,v,.046,3.9,1)
   note(t+.015,v,.042,2.7)
  for i,k in enumerate([[2,4,3,1,2,0],[2,3,4,2,1,3],[1,3,2,4,2,1],[3,2,1,2,3,4]][b%4]):
   if (b+song)%4==2 and i in (1,3):continue
   if (b+song)%8 in [3,7] and i==1:continue
   if (b%8 in [1,6]) and i==0:note(t,q[k]+24,.033,1.65)
   note(t+[0,.25,.75,1,1.25,1.625][i],q[k]+(12 if i<4 else 0),.106 if i<3 else .083,1.7)
  if b%8==7:
   for j in range(3):note(t+1.5+j*.125,q[j+1]+12,.055,1.4)
  for i in range(4):
   if b%8==7 and i==3:continue
   if not song or i!=1:note(t+i*.5,36,.49,.37,3)
   if i%2:note(t+i*.5,30,.117,.19,5)
   note(t+i*.5+.25,40,.071,.17,4)
   if b%4>1:note(t+i*.5+.375,40,.035,.09,4)
  for i in [.02,.75,1.18,1.75]:
   note(t+i,q[0]-12,.223,.49,2)
  if b%8 in (5,6):
   note(t+.125,q[3]+12,.041,1.46,1)
 for delay,gain in [(.375,.24),(.75,.12),(1.125,.07)]:a[int(delay*sr):]+=gain*lead[:-int(delay*sr)]
 return np.tanh((a+lead)*1.27)
# Demo uses actual excerpt positions including a committed seek. A 2s pause is printed into the PCM.
segments=[(0,34,0,8),(34,38,1,0),(38,40,1,68),(40,42,1,70),(42,56,1,70)]
out=np.zeros(56*sr)
for song in range(2):
 base=arrange(song)
 for start,end,idx,cue in segments:
  if idx!=song or start==40:continue
  pos=out[start*sr:end*sr]
  pos[:]=base[cue*sr:cue*sr+len(pos)]
  pos[:240]*=np.linspace(0,1,240)
  fade=int(sr*(2.1 if end==56 else .027))
  pos[-fade:]*=np.linspace(1,0,fade)
pcm=np.round(out*28500).astype('<i2')
with wave.open('demo.wav','wb') as w:w.setparams((1,2,sr,len(pcm),'NONE','NONE'));w.writeframes(pcm.tobytes())
