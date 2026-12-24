# An original instrumental loop. PCM goes to the same DSP as the iOS 16 mixer.
import numpy as np,subprocess as sp,wave
from scipy.signal import butter,sosfilt
sr=48000; dur=52
rng=np.random.default_rng(13)
a=np.zeros(sr*dur)
lead=np.zeros_like(a)
def note(t,p,v,l,mode=0):
 y=lead if mode in (0,1) else a
 i=int(t*sr);x=np.arange(min(len(a)-i,int(sr*l)))/sr
 f=440*2**((p-69)/12);q=2*np.pi*f*x
 if mode==0:
  z=(np.sin(q+.6*np.sin(2*q)*np.exp(-9*x))+.38*np.sin(2.001*q)+.16*np.sin(3*q)+.07*np.sin(4.001*q))*np.exp(-3.6*x)*(1-np.exp(-270*x))
 elif mode==1:
  z=(np.sin(.997*q)+np.sin(1.002*q)+.45*np.sin(2*q))*.5*(1-np.exp(-5*x))*np.exp(-.86*x)
 elif mode==2:
  z=(np.sin(q)+.25*np.sin(2*q)+.24*np.sin(3*q))*np.exp(-4.8*x)*(1-np.exp(-90*x))
 elif mode==3:
  z=np.sin(2*np.pi*(51*x+3.8*(1-np.exp(-43*x))))*np.exp(-15*x)
 else:
  z=sosfilt(butter(2,6300 if mode==4 else 1500,btype='high',fs=sr,output='sos'),rng.normal(size=len(x)))*np.exp((-42 if mode==4 else -20)*x)
  if mode==5:z+=np.sin(2*np.pi*194*x)*np.exp(-30*x)*.48
 y[i:i+len(x)]+=v*z*np.minimum(1,(l-x)*65)
for b in range(26):
 t=b*2
 chord=[[54,57,61,64,68],[50,54,57,61,64],[57,61,64,68,71],[52,56,59,62,66]][b%4]
 for v in chord:note(t,v,.07,3.45,1)
 for i,k in enumerate([[2,4,3,1,2,0],[2,3,4,2,1,3],[1,3,2,4,2,1],[3,2,1,2,3,4]][b%4]):
  if i in (1,3) and b%4==2:continue
  note(t+[0,.25,.75,1,1.25,1.625][i],chord[k]+(12 if i<4 else 0),.118 if i<3 else .095,1.5)
 if b==25: continue
 for i in range(4):
  note(t+i*.5,36,.49,.37,3)
  if i%2: note(t+i*.5,30,.12,.19,5)
  note(t+i*.5+.25,40,.079,.17,4)
  if b%4>1:note(t+i*.5+.375,40,.035,.09,4)
 for i in [.02,.75,1.18,1.75]:note(t+i,chord[0]-12,.23,.49,2)
for delay,gain in [(.375,.27),(.75,.11),(1.125,.06)]:a[int(delay*sr):]+=gain*lead[:-int(delay*sr)]
a+=lead
a=np.tanh(a*1.38)
a[-sr*2:]*=np.linspace(1,0,2*sr)
with wave.open('audio.wav','wb') as w:
 w.setparams((1,2,sr,len(a),'NONE','NONE'));w.writeframes((a*31000).astype('<i2').tobytes())
sp.run(['cc','-std=c11','-O2','drive.c','-lm','-o','drive'],check=True)
arr=np.frombuffer(sp.check_output(['./drive'],input=a.astype('f').tobytes()),dtype='d').reshape(-1,76)
assert np.isfinite(arr).all()
print(np.percentile(arr[:,72:74],[0,20,50,80,99,100],axis=0))
np.save('drive.npy',arr)
