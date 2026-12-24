# Original 96 bpm stereo miniature for the compact module gesture study.
import os, math,numpy as np
from scipy.signal import butter,sosfilt,fftconvolve
import wave
os.chdir(os.path.dirname(os.path.abspath(__file__)))
S=48000
length=20.0
N=int(length*S)
beat=60/96
music=np.zeros((N,2),'f');rhythm=np.zeros_like(music);keys=np.zeros_like(music)
rng=np.random.default_rng(473)
pi=np.pi; tau=2*pi
def buf(d):return np.arange(int(d*S))/S
def put(track,t,voice,amp,pan=0):
 j=int(t*S)
 n=min(N-j,len(voice))
 if n<=0 or j<0:return
 angle=.25*pi*(pan+1)
 track[j:j+n]+=np.asarray(voice[:n,None]*np.array([np.cos(angle),np.sin(angle)])*amp,'f')
def hz(m):return 440*2**((m-69)/12)
def fade(x,k):return 1-np.exp(-x*k)
def edge(t,d):return np.minimum(1.,(t.max()-t)/d)
def filt(y,fr,order=2,kind='low'):
 return sosfilt(butter(order,fr/(S*.5),btype=kind,output='sos'),y)
def key(s,n,a=.11,pan=0,wet=True,duration=1.):
 t=buf(3.4*duration)
 ph=t*tau*hz(n)
 d=t/duration
 y=np.sin(ph+.27*np.sin(2.005*ph)*np.exp(-6*d))+.26*np.sin(2.001*ph)*np.exp(-1.9*d)+.12*np.sin(3.005*ph)*np.exp(-3.6*d)+.073*np.sin(4.015*ph)*np.exp(-6*d)
 y*=fade(t,220)*(.8*np.exp(-3.85*d)+.2*np.exp(-1.7*d))*edge(t,.1)
 put(keys if wet else music,s,y,a,pan)
def chime(s,n,a=.048,pan=.26):
 t=buf(3.6)
 p=hz(n)*tau*t
 y=(np.sin(p+.06*np.sin(t*15))+.23*np.sin(2.009*p)*np.exp(-1.5*t)+.08*np.sin(3.021*p)*np.exp(-3*t)+.09*np.sin(4.19*p)*np.exp(-4*t))
 y*=np.exp(-1.86*t)*fade(t,165)*edge(t,.15)
 put(keys,s,y,a,pan)
def swell(s,m,amp,pan,d=2.52):
 t=buf(d+1.16)
 p=hz(m)*tau*t
 phase=rng.uniform(-pi,pi)
 y=(.50*np.sin(p+phase)+.23*np.sin(p*1.003+phase*.8)+.27*np.sin(p*.996+phase*.4)+.105*np.sin(2*p+phase)*(.5+.5*np.sin(t*2.4+phase))+.060*np.sin(p*3.005+phase))
 env=np.sin(np.minimum(1,t/.61)*pi*.5)**2*np.cos(np.clip((t-(d-.15))/1.30,0,1)*pi*.5)**2
 put(music,s,y*env,amp,pan)
def sub(s,n,a,d):
 t=buf(d);p=tau*t*hz(n)
 env=fade(t,22)*edge(t,.175)*(.75+.25*np.exp(-4*t))
 y=(np.sin(p)+.27*np.sin(2*p)+.075*np.sin(3*p))*env
 put(rhythm,s,y,a)
def kick(s,a):
 t=buf(.48)
 p=tau*(47*t+94*(1-np.exp(-30*t))/30)
 y=fade(t,1100)*edge(t,.09)*np.exp(-9*t)*np.sin(p)
 y+=.09*rng.normal(size=t.size)*np.exp(-155*t)
 put(rhythm,s,y,a)
def snap(s,a):
 t=buf(.26)
 y=filt(rng.normal(size=t.size),np.array([1100,7100]),kind='bandpass')
 env=np.exp(-25*t)+np.exp(-abs(t-.014)*155)+.46*np.exp(-abs(t-.034)*160)
 put(rhythm,s,(y*env+.44*np.sin(tau*222*t)*np.exp(-49*t))*edge(t,.04),a,-.11)
def hat(s,a,pan):
 t=buf(.11);y=filt(rng.normal(size=t.size),np.array([6200,13000]),kind='bandpass')
 put(rhythm,s,y*np.exp(-49*t)*fade(t,900)*edge(t,.01),a,pan)
def air(s,a):
 t=buf(1.65);v=t-.72
 y=filt(rng.normal(size=t.size),np.array([760,4900]),kind='bandpass')
 env=np.exp(-np.abs(v)*6.7)*edge(t,.2)
 put(music,s-.72,y*env,a,-.4)
 put(music,s-.70,y*env,a,.42)
# bass and Rhodes voicings in E major
C=(37,[52,56,59,63,68]); A=(33,[52,56,59,61,64]); B=(35,[51,54,59,61,66]);E=(40,[47,52,56,59,66]);F=(30,[49,52,57,61,68]);G=(32,[51,54,59,63,66])
bars=[A,B, E,B,C, A,E,B, F,G,A, C,B,A, E,B,C, F,A,B, C,B,A, F,B,E,E]
phrases=[
[(0,76),(1,71),(1.5,68),(3,71)],[(0,73),(1.5,71),(2.5,66)],
[(0,76),(1.5,71),(2.5,68)],[(0,66),(1,68),(1.5,71),(3.25,73)],[(0,68),(1.5,64),(3,63)],
[(0,64),(1,68),(1.5,71),(2.5,73)],[(0,71),(1.5,68),(2.5,66),(3,64)],[(0,66),(2,71),(3.5,68)],
[(0,69),(2,66),(3,64)],[(0,63),(1.5,66),(2,68),(3.5,71)],[(0,73),(2,71),(3,68)],
[(0,76),(1,73),(2,71),(3,68)],[(0,75),(1,71),(2,66),(3,68)],[(0,73),(1.5,71),(2.5,68),(3,64)],
[(0,71),(1.5,68),(2,71),(3.5,76)],[(0,75),(1,71),(1.5,68),(2,66)],[(0,73),(1,71),(1.5,68),(2.5,64)],
[(0,66),(2,64),(3.5,61)],[(0,64),(1.5,68),(3,71)],[(0,75),(1.5,76),(2,78)],
[(0,80),(1,76),(2.5,73)],[(0,75),(1.5,71),(2,66),(3,68)],[(0,73),(1.5,71),(2.5,64)],
[(0,69),(1.5,68),(2,66)],[(0,71),(1,66),(2,63),(3,66)],[(0,64),(1.5,68),(2,71),(3,76)],[(0,76)]]
bars=[A,E,B,C,A,F,B,E]
phrases=[phrases[k] for k in [5,6,7,4,10,23,25,26]]
for i,(bass,voicing) in enumerate(bars):
 s=i*4*beat
 amp=.83 if i<2 or i>6 else 1
 for j,m in enumerate(voicing):
  swell(max(0,s-.14),m,.052*amp,[-.34,.32,-.57,.59,.12][j])
  key(s+.018*j,m,[.062,.053,.047,.034,.027][j]*amp,(j-2)*.22,False,1.25)
 if i<7:sub(s,bass,.14*amp,2.30)
 for j,(b,m) in enumerate(phrases[i]):
  key(s+b*beat,m,(.098 if j==0 else .074)*(1-.10*(m>74)),.14*np.sin(i+2*j),True,1.12)
 if i in [0,1,3,5,7]:
  if i:air(s,.028)
  chime(s+.008,voicing[2]+24,.038,-.28)
  chime(s+.155,voicing[3]+24,.024,.29)
  chime(s+.31,voicing[4]+24,.022,.4)
 if i>=2 and i<7:
  for j in [0,2.5] if i%3==1 else [0,2]:
   kick(s+beat*j,.32 if j==0 else .25)
  for j in [1,3]:snap(s+beat*j+.011,.053 if i>4 else .033)
  for j in range(8):
   if j%2 or i>=5:hat(s+beat*.5*j+rng.uniform(0,.012),(.047 if j%2 else .017)*rng.uniform(.67,1),.33*(-1)**j)
  if i>3 and i<=19:
   for j in range(4):
    key(s+beat*(j+.5)+.014,voicing[[1,3,4,2][j]]+12,.029 if j!=1 else .021,.53*(-1)**j,True,.42)
for j,n in enumerate([76,78,80,83,88]):
 chime(17.82+j*.24,n,.039,(-1)**j*.35)
for j in range(5):
 chime(7.5+j*.22,[88,83,80,78,76][j],.020,-.6+j*.3)
# Stereo reflections with an exponentially damped, filtered diffuse tail.
def delay(src,l,r):
 return np.column_stack([np.roll(src[:,1],int(l*S)),np.roll(src[:,0],int(r*S))])
music+=keys
for k in range(1,4):
 dy=delay(keys,beat*.75*k,beat*.75*k+.022);dy[:int((beat*.75*k+.023)*S)]=0;music+=dy*(.24**k)
for ch in (0,1):
 t=buf(2.85)
 impulse=filt(rng.normal(size=t.size),np.array([340,6900]),kind='bandpass')*np.exp(-2.65*t)*fade(t,19)
 impulse[:925]=0;impulse/=np.sqrt((impulse**2).sum())
 music[:,ch]+=.23*fftconvolve(music[:,ch],impulse.astype('f'),mode='full')[:N]
music+=rhythm
t=buf(length)
music*=np.minimum(1,np.minimum(t/.032,(length-t)/1.75))[:,None]
music=np.tanh(1.65*music)
print('peak',np.max(abs(music)),'rms',np.mean(music**2)**.5)
with wave.open('score.wav','wb') as fout:
 fout.setnchannels(2);fout.setsampwidth(2);fout.setframerate(S);fout.writeframes(np.int16(music*32766).tobytes())
