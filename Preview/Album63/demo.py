"""Run sound.py first. Screen reconstruction with the R6 ring measurements from drive.c."""
import numpy as np,math,random,colorsys,subprocess as sp,sys,os,json
from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageChops
from functools import lru_cache
from math import pi,sin,cos
W,H=900,1600
FPS=30
rng=random.Random(34)
fx=np.load("drive.npy")
def mix(a,b,q):
 return tuple(round(x*(1-q)+y*q) for x,y in zip(a,b))
def c(hex):return tuple(bytes.fromhex(hex))
def ease(x):
 x=min(1,max(0,x));return x*x*(3-2*x)
def smooth(t,a,b):return ease((t-a)/(b-a))
def grad(w,h,p,spots=()):
 y,x=np.mgrid[:h,:w]; u=y/h
 data=np.stack([np.interp(u,[z[0] for z in p],[z[1][i] for z in p]) for i in range(3)],axis=2)
 for cx,cy,r,rgb in spots:
  data+=np.exp(-((x-cx)**2+(y-cy)**2)/r**2)[:,:,None]*np.array(rgb)
 return Image.fromarray(np.clip(data,0,255).astype('uint8'))
bg=grad(W,H,[(0,c('161227')),(.55,c('14121e')),(1,c('0a0b11'))],[(190,380,425,(65,33,70)),(665,442,335,(40,27,90)),(430,555,190,(80,27,16))])
def sleeve():
 size=800
 im=grad(size,size,[(0,c('171337')),(.32,c('5c4195')),(.53,c('f97d75')),(.64,c('ffbd7f')),(1,c('30113d'))],[(438,378,210,(60,30,5))])
 dr=ImageDraw.Draw(im)
 for n in range(250):
  x,y=rng.randrange(800),rng.randrange(354);r=rng.choice([.4,.6,1,2])
  dr.ellipse((x-r,y-r,x+r,y+r),fill=(236,212,255))
 for x,y,r in [(276,251,14),(572,170,11),(477,115,6),(166,305,5)]:
  dr.polygon([(x-r,y),(x-1.7,y-2),(x,y-1.45*r),(x+1.7,y-2),(x+r,y),(x+2,y+2),(x,y+1.45*r),(x-2,y+2)],fill='white')
 dr.ellipse((275,232,525,482),fill='#ffdfaf')
 dr.ellipse((289,246,511,468),fill='#fff1c4')
 for j in range(3):
  pts=[(x,428+38*j+33*sin(x/74+j*2.9)+11*sin(x/29+.2*j)+3*sin(x/7)+rng.uniform(-3,3)-abs(x-400)*.26) for x in range(0,801,2)]
  dr.polygon(pts+[(800,800),(0,800)],['#c56881','#814776','#382652'][j])
 water=grad(800,300,[(0,c('f4968d')),(.25,c('944880')),(1,c('181036'))],[(400,8,120,(100,50,18))])
 im.paste(water,(0,500))
 for j in range(1700):
  y=rng.uniform(500,800);x=rng.gauss(400,42+(y-500)*.21)
  dr.line((x,y,x+rng.uniform(2,28),y),fill=mix((255,223,165),(130,66,112),(y-500)/330),width=1)
 for j in range(2):
  X=j*800;sg=1-2*j
  for i in range(82):
   x=rng.uniform(0,270); y=554+60*j+45*sin(x/78)
   h=rng.uniform(.65,1)*(270-x)*.85
   x=X+sg*x
   for k in range(6):
    w=h*(.05+.013*k)
    dr.polygon([(x-w,y-h*.6+h*k*.13),(x,y-h+h*k*.15),(x+w,y-h*.6+h*k*.13)],fill='#191636')
  dr.polygon([(X,464),(X+sg*210,598+60*j),(X+sg*315,615+60*j),(X+sg*79,750+60*j),(X,800)],fill='#191636')
 grain=np.random.default_rng(2).normal(0,3,(800,800,1))
 return Image.fromarray(np.clip(np.asarray(im)+grain,0,255).astype('uint8'))
art=sleeve()
def color():
 rgb=np.array(art.resize((24,24)),dtype=float)/255
 mx=rgb.max(2);sat=1-rgb.min(2)/mx
 wt=(.2+.9*sat)*(.35+.85*mx)
 h,s,v=colorsys.rgb_to_hsv(*((rgb*wt[:,:,None]).sum((0,1))/wt.sum()))
 return tuple(round(i*255) for i in colorsys.hsv_to_rgb(h,min(.95,max(.42,s*1.18+.05)),min(.98,max(.7,v*1.06+.04))))
tint=color()
pink=c('ff89b6');white=c('faf8ff');mute=c('bcb5cf');aqua=c('71e7ff');violet=c('a289ff');gold=c('ffce84');blue=c('65b1ff')
@lru_cache(None)
def font(n,b=False):
 return ImageFont.truetype('/usr/share/fonts/truetype/artifacts/inter/Inter_'+('700Bold' if b else '400Regular')+'.ttf',n)
def txt(d,x,y,s,n,col=white,b=False,align='lm'):
 d.text((x,y),s,font=font(n,b),fill=col,anchor=align)
def rr(d,rect,r,col,border=None,line=1):
 d.rounded_rectangle(rect,r,fill=col,outline=border,width=line)
def pill(d,x,y,w,h,col):
 rr(d,(x,y,x+w,y+h),h//2,col)
def dot(d,x,y,r,col):d.ellipse((x-r,y-r,x+r,y+r),fill=col)
def star(x,y,r,k=4,turn=0):
 return [(x+cos(i*pi/k+turn)*(r if i%2==0 else .43*r),y+sin(i*pi/k+turn)*(r if i%2==0 else .43*r)) for i in range(2*k)]
def heart(n):
 return [(n*(.5+.46*sin(t)**3),n*(.437-.031*(13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t)))) for t in np.linspace(0,2*pi,250)]
def shape(n,mode,r):
 mask=Image.new('L',(n,n));dr=ImageDraw.Draw(mask)
 if mode==2:dr.polygon(heart(n),fill=255)
 elif mode==1:
  for s,w,o in [(.583,0,1),(.6375,.0556,.8),(.7525,.0602,.6),(.8733,.0623,.4),(1,.0648,.2)]:
   k=n*(1-s)*.5-n*w*.5;dr.ellipse((k,k,n-k,n-k),fill=255 if not w else None,outline=int(255*o),width=max(1,round(w*n)))
 else:rr(dr,(0,0,n-1,n-1),int(min(.5,r)*n),255)
 return mask
# Random draws are seeded. Geometry and lifetime match CCPMSpokes.
sparks=[]; sparkFrames=[]
for i,row in enumerate(fx):
 E=row[72];t=i/60
 limit=0 if t<24 or 30<=t<44 else round(50*smooth(t,24.45,26.7)) if t<30 else 24
 sparks=sparks[:limit]
 if len(sparks)<limit and E>=.08 and rng.random()<min(.4,.035+.3*E):
  a=rng.random();v=rng.random();r=rng.random();life=1.9+1.4*v
  sparks.append((t,a*2*pi,31.5+2.5*r,5+7*v+4*E,1.4*(a-.5),r*2*pi,life,rng.randrange(4)))
 sparks=[p for p in sparks if t-p[0]<p[-2]]
 sparkFrames.append(list(sparks))
def config(t):
 ring=10<=t<24 or t>=44 or t<4
 rot=36<=t<40 or t>=44 or t<4
 grad=13<=t<24 or t>=44 or t<4
 zoom=20<=t<24 or t>=44 or t<4
 mode=1 if 30<=t<33 else 2 if 33<=t<36 else 0
 progress=t<20 or t>=44
 thick=round((.05+9.95*smooth(t,7,8.5)-7*smooth(t,8.5,9.7))*20)/20 if 4<=t<10 else 3
 ringA=.88-.7*smooth(t,17,18)+.77*smooth(t,18,19)
 strength=1+1.5*smooth(t,15,16)-1.1*smooth(t,16,17)
 if t>=24:strength=1.3
 return ring,rot,grad,zoom,mode,progress,thick,ringA,strength
def disc(im,t,x,y,sz,base=False):
 ring,rot,gradient,zoom,mode,progress,w,opacity,strength=config(t)
 if base:ring=rot=gradient=zoom=mode=progress=False
 index=round(t*60);row=fx[index]
 size=sz*(row[73] if zoom else 1)
 unit=size/64
 r=round(size*.5)
 if ring:
  glow=Image.new('RGBA',im.size)
  dr=ImageDraw.Draw(glow)
  pts=[]
  for k,val in enumerate(row[:72]):
   a=2*pi*k/72-pi/2;X,Y=cos(a),sin(a)
   start=row[75] if progress else 32.75
   stop=start+1.5+8.5*val*strength
   p=(x+unit*start*X,y+unit*start*Y);q=(x+unit*stop*X,y+unit*stop*Y)
   u=1-abs(t%4.8/2.4-1)
   rgb=mix(aqua,pink,float(np.interp(.5+.5*X,[.48*u,.18+.64*u,.52+.48*u],[0,1,0]))) if gradient else tint
   pts.append((p,q,rgb))
   if not gradient:dr.line([p,q],rgb+(round(95*opacity),),max(1,round(4.4*unit)))
  if not gradient: im.paste(glow,(0,0),glow)
  dr=ImageDraw.Draw(im,'RGBA')
  for p,q,col in pts:
   for width,ink,alpha in ([(2.3,col,opacity)] if gradient else [(2,col,.56*opacity),(.85,mix(col,white,.58),.92*opacity)]):
    wid=max(1,round(width*unit));rgba=ink+(round(255*alpha),)
    dr.line([p,q],rgba,wid)
    for pt in (p,q):dot(dr,*pt,wid*.49,rgba)
 if not base:
  dr=ImageDraw.Draw(im,'RGBA')
  for born,a,rad,speed,spin,turn,life,style in sparkFrames[index]:
   age=t-born; f=age/life;dist=(rad+age*speed)*unit;px=x+cos(a)*dist;py=y+sin(a)*dist
   alpha=.05+.95*smooth(t,28.6,29.6) if 28.5<=t<30 else .9
   ink=mix(gold,pink,.5+.5*sin(1.1*t+pi*.76)) if t>=26.8 else tint
   col=ink+(round(230*alpha*min(1,f/.16,(life-age)/.72)),)
   radius=(.72+.48*f)*unit*[3.8,4,2.45,4.6][style]
   if style==2:dot(dr,px,py,radius,col)
   else:
    k=[3,4,0,4][style]
    pts=star(px,py,radius,4,turn+age*spin) if style==3 else [(px+radius*cos(j*2*pi/k+turn+age*spin),py+radius*sin(j*2*pi/k+turn+age*spin)) for j in range(k)]
    dr.line(pts+pts[:1],col,max(1,round(unit*.94)),joint='curve')
 n=2*r; img=art.resize((n,n),Image.Resampling.BILINEAR)
 if rot: img=img.rotate(-math.degrees(row[74]-(fx[2160,74] if 36<=t<40 else fx[2640,74] if t>=44 else 0)),resample=Image.Resampling.BICUBIC)
 corner=.5 if ring or rot else .225
 if 40<=t<44:corner=min(.5,(30*smooth(t,40.6,42.3)-20*smooth(t,42.5,43.6))/51.2)
 im.paste(img,(x-r,y-r),shape(n,mode,corner))
 if progress:
  col=gold if 4<=t<6.25 else pink
  dr=ImageDraw.Draw(im,'RGBA')
  R=unit*(max(36,32.75+w)-w*.5) if ring else r+unit*(w*.5+.75)
  box=(x-R,y-R,x+R,y+R);th=max(1,round(unit*w))
  rad=min(R,corner*n+R-r)
  if not ring:
   # Walk a rounded rectangle, keeping progress tied to the track.
   points=[]
   for j,(cx,cy) in enumerate([(R-rad,-R+rad),(R-rad,R-rad),(-R+rad,R-rad),(-R+rad,-R+rad)]):
    for aa in np.linspace(-pi/2+j*pi/2,j*pi/2,75):
     points.append((x+cx+rad*cos(aa),y+cy+rad*sin(aa)))
   points.append(points[0]);points=np.asarray(points);axis=np.r_[0,np.linalg.norm(np.diff(points,axis=0),axis=1).cumsum()]
   pts=[tuple(p) for p in points]
   rr(dr,(box[0]-th/2,box[1]-th/2,box[2]+th/2,box[3]+th/2),int(rad+th/2),None,col+(65,),th);val=t/52*axis[-1]
   end=np.searchsorted(axis,val)
   endpt=(float(np.interp(val,axis,points[:,0])),float(np.interp(val,axis,points[:,1])))
   dr.line(pts[:end]+[endpt],col,th,joint='curve')
   for xx,yy in pts[:end]+[endpt]:dot(dr,xx,yy,th/2,col)
  else:
   box=(x-R-th/2,y-R-th/2,x+R+th/2,y+R+th/2)
   dr.ellipse(box,outline=col+(59,),width=th);dr.arc(box,-90,360*t/52-90,fill=col,width=th)
def bar(d,x,y,w,h,f,rgb):
 pill(d,x,y,w,h,c('504959'));pill(d,x,y,max(h,w*f),h,rgb)
def toggle(d,x,y,on):
 pill(d,x,y-23,78,46,c('30d158') if on else c('514e5c'));dot(d,x+(55 if on else 23),y,19,white)
def player(im,t,top,base=False):
 d=ImageDraw.Draw(im)
 x=54;w=792;h=514;ratio=w/256
 rr(d,(x,top,x+w,top+h),82,c('30273d') if base else c('372941'),c('584464'),2)
 y=top+134
 disc(im,t,x+155,y,158 if base else 130,base)
 txt(d,354,y-31,'Dưới trời sao',41,white,True);txt(d,354,y+30,'Music Plus',36,mute)
 bar(d,231,top+295,438,12,t/52,white)
 txt(d,90,top+299,'0:%02d'%int(t),29,mute);txt(d,810,top+299,'−0:%02d'%(52-int(t)),29,mute,False,'rm')
 cy=top+414
 for step in [-1,1]:
  for offset in [-21,21]:
   k=450+step*270+offset
   d.polygon([(k+step*21,cy),(k-step*20,cy-29),(k-step*20,cy+29)],white)
 for xx in (421,459):rr(d,(xx,cy-34,xx+21,cy+34),6,white)
def settings(im,t,title,rows,desc=''):
 d=ImageDraw.Draw(im)
 y=853
 txt(d,68,y-44,title,34,white,True)
 ht=sum(136 if v[0]=='num' else 119 if v[0]=='choice' else 95 for v in rows)
 rr(d,(46,y,854,y+ht),38,c('24232e'),c('393743'),2)
 for j,v in enumerate(rows):
  kind,label,value,*args=v
  if j:d.line((79,y,852,y),c('44414d'),2)
  if kind=='num':
   lo,hi,units,precision=args
   txt(d,80,y+39,label,31)
   txt(d,812,y+39,(f'{value:.{precision}f}'+units).replace('.',','),30,mute,False,'rm')
   u=(value-lo)/(hi-lo);bar(d,150,y+92,600,8,u,blue)
   dot(d,150+600*u,y+96,22,white)
   txt(d,97,y+96,'−',40,mute,False,'mm');txt(d,804,y+96,'+',40,mute,False,'mm')
   y+=136
  elif kind=='choice':
   txt(d,80,y+27,label,28,mute);rr(d,(76,y+53,823,y+108),16,c('3a3946'))
   for z,val in enumerate(args):
    xx=80+373*z
    if z==value:rr(d,(xx,y+56,xx+367,y+105),14,c('656472'))
    txt(d,xx+184,y+80,val,28,white,z==value,'mm')
   y+=119
  else:
   txt(d,80,y+47,label,31)
   if kind=='color':dot(d,777,y+47,28,white);dot(d,777,y+47,25,value)
   if kind=='switch':toggle(d,740,y+47,value)
   if kind=='file':txt(d,809,y+47,value,28,blue,False,'rm')
   y+=95
 if desc:txt(d,76,y+51,desc,27,mute)
def intro(im,t):
 d=ImageDraw.Draw(im)
 txt(d,54,192,'Hiệu Ứng Bìa Album',65,white,True)
 txt(d,57,274,'Trung Tâm Điều Khiển Music Plus',34,mute)
 player(im,t,389)
 txt(d,66,1017,'Music Plus',37,white,True)
 rr(d,(46,1082,854,1382),38,c('252230'),c('423a50'),2)
 if t>1.5:rr(d,(47,1232,853,1381),31,mix(c('252230'),c('56324c'),smooth(t,1.5,2)))
 for j,(title,note) in enumerate([('Bố Cục Trình Phát','Chỉnh Vị Trí Và Kích Thước Các Thành Phần'),('Hiệu Ứng Bìa Album','Chỉnh Vòng Nhịp, Hiệu Ứng Hạt Và Mặt Nạ')]):
  y=1134+150*j;txt(d,82,y,title,35,white,True);txt(d,82,y+56,note,27,mute)
  d.line([(794,y+5),(811,y+22),(794,y+39)],mute,5)
 d.line((78,1231,824,1231),c('463e4f'),2)
def frame(i):
 t=i/FPS
 im=bg.copy();d=ImageDraw.Draw(im)
 for j,h in enumerate([19,34,49,28,17]):
  hh=h*(.7+fx[2*i,72]);pill(d,55+12*j,76-hh/2,7,hh,pink)
 txt(d,132,76,'Music Plus',35,white,True);txt(d,842,76,'MÔ PHỎNG   /   1.2.6-63',23,mute,True,'rm')
 ring,rot,gradient,zoom,mode,progress,w,opacity,strength=config(t)
 if t<4:intro(im,t)
 elif t>=44:
  txt(d,54,182,'So sánh trong ô 3×2',54,white,True)
  txt(d,62,292,'Bản 62  ·  Bìa gốc',30,mute,True);player(im,t,346,True)
  txt(d,62,946,'Bản 63  ·  Kết hợp hiệu ứng',30,pink,True);player(im,t,998)
 else:
  sz=311 if ring else 344 if t<10 else 362 if t<30 else 430
  disc(im,t,450,421,sz)
  txt(d,450,722,'Dưới trời sao',38,white,True,'mm')
  if t<10:
   settings(im,t,'Vòng Tròn Tiến Độ',[('switch','Vòng Tiến Độ Trên Bìa',True),('color','Màu Vòng Tiến Độ',gold if t<6.25 else pink),('num','Độ Dày Vòng',w,.05,10,' pt',2)])
   if 5<=t<7:
    rr(d,(120,1024,785,1468),40,c('32313c'),c('54515c'),2)
    txt(d,163,1080,'Màu vòng tiến độ',34,white,True);txt(d,742,1080,'Xong',30,blue,True,'rm')
    for j in range(4):
     for k in range(8):
      hue=k/8;rgb=tuple(int(v*255) for v in colorsys.hsv_to_rgb(hue,.35+.2*j,.99-.12*j))
      if (j,k)==(1,7):rgb=pink
      if (j,k)==(1,1):rgb=gold
      x=189+75*k;y=1162+77*j
      if j==1 and k==(1 if t<6.25 else 7):dot(d,x,y,36,white)
      dot(d,x,y,30,rgb)
  elif t<16:
   rows=[('switch','Vòng Nhịp Quanh Bìa Album',True),('choice','Kiểu Vòng Nhịp',int(gradient),'Theo Bìa','Dải Màu')]
   if gradient:rows.extend([('color','Màu Đầu',aqua),('color','Màu Cuối',pink)])
   rows.append(('num','Cường Độ Nhịp',strength,.3,2.5,'×',2))
   settings(im,t,'Ảnh Bìa Theo Nhịp Nhạc',rows)
  elif t<24:
   rows=[('num','Cường Độ Nhịp',strength,.3,2.5,'×',2),('num','Độ Đục Của Nhịp',opacity,.05,1,'',2),('switch','Phóng To Theo Bìa Nhịp',zoom)]
   if zoom:rows.append(('num','Mức Phóng To',2.5,.3,2.5,'×',2))
   settings(im,t,'Ảnh Bìa Theo Nhịp Nhạc',rows)
  elif t<30:
   rows=[('switch','Hạt Theo Nhịp',True),('choice','Kiểu Màu Hạt',int(t>=26.8),'Theo Bìa','Dải Màu')]
   if 26.8<=t<28.5:rows+= [('color','Màu Đầu',gold),('color','Màu Cuối',pink)]
   rows+=[('num','Số Hạt',round(50*smooth(t,24.45,26.7)),0,50,'',0)]
   if not 26.8<=t<28.5:rows.append(('num','Độ Đục Của Hạt',.9 if t<27 else .05+.95*smooth(t,28.6,29.6),.05,1,'',2))
   settings(im,t,'Hạt Theo Nhịp',rows)
  elif t<36:
   rows=[('switch','Mặt Nạ Bìa',True),('choice','Loại Mặt Nạ',int(mode==2),'Có Sẵn','Tuỳ Chỉnh')]
   if mode==2:rows.append(('file','Chọn Ảnh Mặt Nạ','Đã chọn   ›'))
   settings(im,t,'Mặt Nạ Ảnh Bìa',rows,'Mẫu có sẵn gồm một đĩa giữa và bốn vòng mờ.' if mode==1 else 'Mặt nạ trái tim minh hoạ ảnh PNG từ thư viện.')
  else:
   rows=[('switch','Xoay Ảnh Bìa',rot)]
   if rot:rows.append(('num','Tốc Độ Xoay',.2 if t<37 else 1. if t<38 else 5.,.2,5,'×',2))
   rows.append(('switch','Bo Góc',not rot))
   if not rot:rows.append(('num','Bán Kính Góc',round(30*smooth(t,40.6,42.3)-20*smooth(t,42.5,43.6)),0,30,' pt',0))
   settings(im,t,'Kiểu Hiển Thị Bìa Album',rows,'Bìa tròn khi xoay hoặc khi bật vòng nhịp.' if rot else 'Đã tắt xoay và vòng nhịp để xem độ bo góc.')
 for a,b in [(0,4),(4,10),(10,20),(20,24),(24,30),(30,36),(36,40),(40,44),(44,52)]:
  x=56+788*a/52
  pill(d,x,1554,788*(b-a)/52-6,6,c('433a51'))
  if t>a:pill(d,x,1554,max(6,(788*(b-a)/52-6)*min(1,(t-a)/(b-a))),6,pink)
 return im
if __name__=='__main__':
 if len(sys.argv)>1:
  for sec in sys.argv[1:]:frame(round(float(sec)*FPS)).resize((360,640),Image.Resampling.LANCZOS).save('sample'+sec+'.png')
 else:
  command=['ffmpeg','-y','-loglevel','error','-f','rawvideo','-s','900x1600','-pix_fmt','rgb24','-framerate','30','-i','-','-i','audio.wav','-vf','scale=810:1440:flags=lanczos,format=yuv420p','-c:v','libx264','-threads','4','-preset','veryfast','-crf','16','-c:a','aac','-b:a','160k','-movflags','+faststart','-shortest','MusicPlus-63-Album.mp4']
  pipe=sp.Popen(command,stdin=sp.PIPE)
  for i in range(52*FPS):pipe.stdin.write(frame(i).tobytes())
  pipe.stdin.close();assert pipe.wait()==0
