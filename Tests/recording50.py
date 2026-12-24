import numpy as np, subprocess as sp
# No device data included. Pass the original, unmodified MOV locally.
import sys,json
if len(sys.argv)!=2:raise SystemExit("usage: python3 Tests/recording50.py IMG_2312.MOV")
movie=sys.argv[1]
info=json.loads(sp.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_entries','stream=width,height:frame=best_effort_timestamp_time','-of','json',movie]))
assert info['streams'][0]['width']==886 and info['streams'][0]['height']==1920
pts=np.array([float(x['best_effort_timestamp_time']) for x in info['frames']])
assert len(pts)==1054 and np.all(np.diff(pts)>0)
bounds=[(1.107,1.435,1.49),(4.177,4.479,4.54),(7.813,8.091,8.146),(11.06,11.359,11.41),(14.09,14.421,14.5),(17.149,17.464,17.53),(19.58,19.901,19.968)]
shape=(820,443,3)
# Extract only the grid below the navigation bar, avoiding all status overlays.
areas=[(731,269),(731,461),(156,1229),(348,1229),(539,1229),(731,1229),(156,1421)]
Y,X=np.mgrid[0:820,0:443];X=X*2+1;Y=Y*2+159
def ring(cx,cy):
 a=abs(X-cx)-42;b=abs(Y-cy)-42
 dist=np.hypot(np.maximum(a,0),np.maximum(b,0))+np.minimum(np.maximum(a,b),0)-37
 return (dist>=-36) & (dist<=10)
masks=[ring(*q) for q in areas]
outside=~np.logical_or.reduce(masks)
big=[(66,170,637,553),(65,554,444,1128),(447,555,833,1128),(251,1331,826,1700)]
regions=[(X>=l)&(Y>=t)&(X<r)&(Y<b)&outside for l,t,r,b in big]
cmd=['ffmpeg','-nostdin','-v','error','-threads','3','-i',movie,'-filter_threads','2','-vf','crop=886:1640:0:158,scale=443:820:flags=area:in_range=full:out_range=full','-map','0:v:0','-fps_mode','passthrough','-pix_fmt','rgb24','-f','rawvideo','-']
p=sp.Popen(cmd,stdout=sp.PIPE)
group=[];results=[];k=0
for i,t in enumerate(pts):
 raw=p.stdout.read(np.prod(shape)); assert len(raw)==np.prod(shape)
 if k>=7:continue
 lo,hi,ref=bounds[k]
 if lo<=t<=hi:group.append((t,np.frombuffer(raw,'uint8').reshape(shape)))
 if t>=ref:
  refimg=np.frombuffer(raw,'uint8').reshape(shape).astype('int16')
  q=[]
  for u,a in group:
   diff=np.max(np.abs(a-refimg),axis=-1)
   change=diff>58
   stats=[(change & mask).sum() for mask in masks+regions+[outside]]
   q.append(stats);results.append([u,k]+stats)
  q=np.array(q)
  print('%d  %.3f – %.3f  n=%d   1x1 min=%d  large max=%d  outside max=%d   mean inside=%.1f'%(k+1,group[0][0],group[-1][0],len(q),np.min(q[:,:7]),np.max(q[:,7:-1]),np.max(q[:,-1]),q[:,:7].sum(axis=1).mean()),flush=True)
  k+=1;group=[]
assert len(p.stdout.read())==0 and p.wait()==0
res=np.asarray(results)
assert len(res)==129 and (res[:,2:9]>15).all() and res[:,-1].max()==0
print('N=%d selected from %d frames. %d/7 small vs %d/4 large per frame (threshold 15 pixels each, max RGB delta >58).'%(len(res),len(pts),((res[:,2:9]>15).sum(axis=1)).min(),((res[:,9:13]>15).sum(axis=1)).max()))
print('Inside %d, outside %d'%(res[:,2:9].sum(),res[:,-1].sum()))
