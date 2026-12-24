import numpy as np, wave,subprocess
from scipy.ndimage import gaussian_filter1d
with wave.open('audio.wav') as f:
 a=np.frombuffer(f.readframes(f.getnframes()),dtype='<i2').astype(np.float32)/32768.
features=np.frombuffer(subprocess.check_output('./bands',input=a.tobytes()),dtype=np.float64).reshape(-1,52)
print('features',features.shape,np.round(np.percentile(features[:,[0,5,9,15,20,24,29,36,42,47,48,49,50,51]],[10,50,90,99],axis=0),3))
print('spawn',features[:,50].sum())
# C spectrum from the actual soundtrack. Use a quick rise and a slower decay.
raw = np.maximum(features[:,:48],0)
# Low frequencies should retain body through the groove, high hats should fall quickly.
half=gaussian_filter1d(raw,0.65,axis=1)
low=half[:,:3].mean(axis=1); rms=features[:,51]
hit=np.clip(.6*(low-.1)/.55+.4*(rms-.09)/.23,0,1)
def env(arr,rise,fall):
 val=arr[0]*0; out=[]
 for q in arr:
  val=val+(q-val)*np.where(q>val,rise,fall)
  out.append(val)
 return np.array(out)
bass=env(hit,.78,.16)
energy=env(np.clip((rms-.042)/.22,0,1),.75,.18)
data=env(half**.73,.74,np.linspace(.17,.12,48))
data=np.clip(data*1.23,0,1)
spect=np.column_stack([data,bass,energy,features[:,50],features[:,49]])
spect.astype('float32').tofile('profile.bin')
print('first beat',np.round(spect[:30,48],2),len(spect))
