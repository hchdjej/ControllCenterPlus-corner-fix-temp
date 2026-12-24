"""Make the static UI and original twilight scene for the 1x1 test animation."""
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter
from math import sin,cos,pi
from functools import lru_cache
from pathlib import Path
import os
W,H=1080,1920
rng=np.random.default_rng(12650)
@lru_cache(None)
def font(s,i=0):
 path=os.environ.get('FONT_ROOT','/usr/share/fonts/truetype/artifacts/')
 name=['inter/Inter_400Regular','inter/Inter_700Bold','manrope/Manrope_700Bold','dm-mono/DMMono_400Regular'][i]
 return ImageFont.truetype(str(Path(path)/(name+'.ttf')),s)
white='#F5F9FF';mut='#B9C8DE';ice='#7AF1D7';violet='#C1ABFF'
def label(d,x,y,txt,s,col=white,f=0,anchor='lm',width=980):
 while d.textlength(txt,font=font(s,f))>width:s-=1
 d.text((x,y),txt,col,font=font(s,f),anchor=anchor)
def save(file,img):Path(file+'.raw').write_bytes(img.tobytes())
def landscape():
 y,x=np.mgrid[0:H,0:W].astype('f')
 ramps=[(0,9,13,28),(260,14,23,43),(460,23,44,85),(675,67,87,149),(865,186,133,176),(1000,249,181,163),(1080,227,142,135),(1130,54,63,119),(1300,15,28,54),(1440,10,18,34),(1830,11,16,29),(1919,9,14,28)]
 rgb=np.stack([np.interp(y,[a[0] for a in ramps],[a[i] for a in ramps]) for i in (1,2,3)],axis=2).astype('f')
 def blob(xc,yc,w,h):return np.exp(-((x-xc)/w)**2-((y-yc)/h)**2)
 for xc,yc,w,h,c in [(828,626,440,400,[67,29,29]),(781,653,170,170,[100,61,33]),(156,490,550,490,[-6,17,10]),(910,1390,460,650,[2,14,22]),(268,940,278,104,[16,22,22])]:
  rgb+=blob(xc,yc,w,h)[...,None]*np.array(c)
 d0=np.hypot(x-775,y-650)
 rgb+=np.clip(84.5-d0,0,1)[...,None]*(np.array([255,242,214])-rgb)
 for k in range(68):
  xc,yc=rng.uniform(-100,1180),rng.uniform(612,991)
  xl,yl=rng.uniform(32,400),rng.uniform(1.5,10)
  l=int(yc-yl*4);r=int(yc+yl*4)
  rgb[l:r]+=np.exp(-((x[l:r]-xc)/xl)**2-((y[l:r]-yc+2.3*np.sin(x[l:r]/72))/yl)**2)[...,None]*rng.uniform(-10,15)
 for i in range(6):
  t=np.arange(W,dtype='f')
  path=810+51*i+54*np.sin(t/173+i*1.34)+46*np.cos(t/245+1.1*i)
  path-=np.abs(t-604)/650*(59+17*i)
  for freq in [5,12,25,52,143,362]:
   path+=np.interp(t,np.linspace(0,W-1,freq),rng.normal(size=freq))*(21*(5/freq)**.71)
  path=np.minimum(1099,path)
  color=[[180,121,154],[134,97,148],[93,79,137],[61,66,119],[36,52,104],[17,37,73]][i]
  depth=y-path
  gain=np.clip(depth+.5,0,1)[...,None]
  rgb+=(np.array(color)+np.clip(depth/138,0,1)[...,None]*np.array([22,5,6])-rgb)*gain
 for j in range(1100,1450):
  t=(j-1100)/350;u=rng.normal(0,1.5+t*12)
  z=int(max(0,1099-1.16*(j-1100)+u))
  refl=rgb[z]*np.array([.82,.86,.91])
  rgb[j]=(1-t)**1.25*refl+(1-(1-t)**1.25)*rgb[j]
  if rng.random()<.67:
   p=int(rng.normal(774,13+t*53));xx=int((1+t)*rng.uniform(8,62))
   rgb[j]+=np.exp(-((np.arange(W)-p)/xx)**2)[:,None]*np.array([145,90,65])*(1-t)**2
 # Dark slopes, fine pines and a narrow strip of reflected light.
 base=Image.fromarray(rgb.clip(0,255).astype('uint8'));d=ImageDraw.Draw(base)
 for x0,sgn,width,level in [(0,1,488,1084),(1079,-1,221,1110),(0,1,320,1172),(1079,-1,366,1220)]:
  pts=[]
  for j in range(width):
   h=(1-j/width)
   xx=x0+j*sgn;yy=level-327*h**1.4+28*sin(j/63.)*h+14*sin(j/28)*h+3*sin(j/6)*h
   pts.append((xx,yy))
   if j%4==0:
    size=h*rng.uniform(16,80)
    d.line((xx,yy,xx,yy-size),'#101E39',width=1)
    for u in range(3,11):
     scale=h*size*u/109
     a=yy-size*(1-u/11)
     d.polygon([(xx,a-size*.22),(xx-scale,a),(xx+scale,a)],fill='#101E39')
  d.polygon(pts+[(pts[-1][0],level+5),(x0,1350)],'#101E39')
 for _ in range(366):
  x0,y0=rng.uniform(0,W),rng.uniform(303,798)
  if (x0-775)**2+(y0-650)**2<90**2:continue
  e=rng.uniform(.6,1.6);a=rng.uniform(.20,.81);c=base.getpixel((int(x0),int(y0)))
  d.ellipse((x0-e,y0-e,x0+e,y0+e),fill=tuple(int(k*(1-a)+249*a) for k in c))
 array=np.array(base).astype('f')
 b=np.clip((y-1170)/264,0,1);b=b*b*(3-2*b)
 array+=(np.array([10,17,32])-array)*b[...,None]
 array+=blob(908,1540,484,340)[...,None]*np.array([1,12,15])
 array+=rng.normal(0,.84,(H,W,1))
 return Image.fromarray(array.clip(0,255).astype('uint8'))
def glyph(index):
 m=4;n=m*132
 a=Image.new('L',(n,n));d=ImageDraw.Draw(a)
 def line(pts,b=9):
  z=[(m*x,m*y) for x,y in pts];d.line(z,fill=255,width=m*b,joint='curve')
  for x,y in [pts[0],pts[-1]]:circle(x,y,b/2)
 def circle(x,y,r,c=255):d.ellipse(((x-r)*m,(y-r)*m,(x+r)*m,(y+r)*m),c)
 def poly(pts,c=255):d.polygon([(m*x,m*y) for x,y in pts],c)
 def rect(x,y,w,h,r,c=255):d.rounded_rectangle((x*m,y*m,(x+w)*m,(y+h)*m),r*m,c)
 def star(x,y,r):
  pts=[]
  for i in range(360):
   v=i*pi/180
   pts.append((x+r*cos(v)**3,y+r*sin(v)**3))
  poly(pts)
 if index==0:
  circle(62,68,48);circle(84,46,46,0);star(95,40,19);star(72,63,9)
 if index==1:
  for r in (37,60,83):
   line([(66+r*sin(theta),108-r*cos(theta)) for theta in np.linspace(-.732,.732,88)],13)
  circle(66,96,9)
 if index==2:
  rect(37,14,58,13,6);rect(49,46,34,72,12)
  poly([(37,33),(95,33),(93,40),(82,56),(50,56),(39,40)])
  rect(57,56,18,30,9,0);circle(66,65,6)
 if index==3:
  star(49,70,49);star(96,34,28);star(92,97,17)
 if index==4:
  poly([(14,57),(53,57),(44,22),(51,22),(75,57),(106,58),(119,63),(121,66),(118,70),(107,74),(75,74),(51,110),(44,110),(53,74),(14,74),(6,86),(2,86),(6,66),(2,46),(7,46)])
  a=a.rotate(30,resample=Image.Resampling.BICUBIC,center=(66*m,66*m))
 if index==5:
  for i,b in enumerate([22,52,82,40,70,41,20]):
   x=15+17*i;line([(x,66-b/2),(x,66+b/2)],10)
 if index==6:
  for i in range(5):
   u=i*2*pi/5-pi/2
   circle(66+32*cos(u),66+32*sin(u),20)
  circle(66,66,24);circle(66,66,12,0);circle(66,66,5)
 if index==7:
  poly([(41,22),(41,110),(110,66)]);circle(46,27,5);circle(46,105,5)
 return a.resize((114,114),Image.Resampling.LANCZOS)
names=['3 Trắng Nối Đuôi','Audi 7 Màu','Cực Quang','Song Tinh','Mưa Sao Băng','Sóng Biển','Hoa Anh Đào']
colors=['#B0D7FF','#BCA9FF','#66F1D9','#EC98FF','#FDB677','#75D1FF','#FFA7C8','#F0BCFB']
def plate(bg):
 fg=Image.new('RGB',(W,H));mask=Image.new('L',(W,H));d=ImageDraw.Draw(fg)
 blur=bg.filter(ImageFilter.GaussianBlur(57))
 for k in range(8):
  x,y=94+(k%3)*308,450+(k//3)*308
  w,h=(584 if k==7 else 276),276
  Y,X=np.mgrid[0:h,0:w].astype('f');dx=np.abs(X+.5-w/2)-(w/2-67);dy=np.abs(Y+.5-h/2)-(h/2-67)
  sdf=67-np.hypot(np.maximum(0,dx),np.maximum(0,dy))-np.minimum(0,np.maximum(dx,dy))
  m=Image.fromarray(np.uint8(np.clip(sdf+.5,0,1)*255))
  mask.paste(m,(x,y))
  tint=np.array([int(colors[k][i:i+2],16) for i in (1,3,5)])
  p=np.array(blur.crop((x,y,x+w,y+h)))*.23+[11,17,34]
  p+=(np.exp(-((X-w*.46)/182)**2-((Y-36)/195)**2)*.185)[...,None]*tint
  p+=np.exp(-np.maximum(0,sdf)/2.5)[...,None]*[16,22,29]
  fg.paste(Image.fromarray(np.uint8(p)),(x,y))
  if k<7:
   fg.paste(white,(x+81,y+51,x+195,y+165),glyph(k))
   label(d,x+138,y+210,names[k],24,'#F4F8FF',1,'mm',223)
  else:
   d.ellipse((x+38,y+44,x+126,y+132),fill='#E4D2FA')
   fg.paste('#24334F',(x+54,y+60,x+110,y+116),glyph(k).resize((56,56),Image.Resampling.LANCZOS))
   label(d,x+151,y+68,'Dạ khúc',37,white,2)
   label(d,x+152,y+117,'Ô đối chiếu  2 × 1',26,'#E6D7FD',0)
   for u in range(63):
    t=u/62
    level=7+24*abs(sin(2*pi*2*t+.57))+13*abs(sin(39*t))+4*cos(84*t)
    z=x+44+8*u
    d.rounded_rectangle((z,y+202-level,z+4,y+202+level),2,'#DECAFF' if u<26 else '#8479AA')
 save('buttons',fg);save('coverage',mask)
titles=['Bảy kiểu viền 1×1','Vuốt nhanh','Giữ giữa chừng','Đổi hướng vuốt','Đóng rồi mở lại']
subs=['Mỗi ô nhỏ minh họa một kiểu viền.','Viền biến mất cùng ô điều khiển.','Độ sáng giữ nguyên khi ngón tay dừng lại.','Viền tiếp tục từ độ sáng hiện tại.','Khi đóng hẳn, chỉ còn lại hình nền.']
def main():
 bg=landscape();plate(bg)
 d=ImageDraw.Draw(bg)
 # Three open arcs, all in the same coordinate system as the controls.
 d.rounded_rectangle((60,65,115,120),18,outline=ice,width=4)
 d.rounded_rectangle((74,79,101,106),9,outline='#CEBBFF',width=4)
 d.rectangle((87,61,105,71),fill='#0B1325')
 d.ellipse((93,60,104,71),white)
 label(d,137,92,'ControllCenter Plus',34,white,2)
 label(d,1017,93,'1.2.6-50',32,mut,3,'rm')
 d.line((62,164,1018,164),'#384757',2)
 label(d,63,1433,'MÔ PHỎNG CHUYỂN ĐỘNG',29,ice,1)
 for y,cap,clr in [(1540,'Độ mở',white),(1654,'Độ sáng viền',ice)]:
  label(d,63,y,cap,34,clr,1)
  d.rounded_rectangle((336,y-6,843,y+6),6,fill='#384359')
 d.line((62,1753,1018,1753),'#36495A',2)
 label(d,62,1825,'7 ô nhỏ   /   1 ô đối chiếu',30,mut,0);label(d,1018,1825,'60 FPS',30,mut,3,'rm')
 for i,name in enumerate(titles):
  fr=bg.copy();d=ImageDraw.Draw(fr)
  label(d,60,253,name,75,white,2)
  label(d,62,340,subs[i],36,'#D6D9EA')
  label(d,1017,1433,'0%d / 05'%(i+1),31,mut,3,'rm')
  save('bg%d'%i,fr)
 for a in range(101):
  im=Image.new('L',(165,67));label(ImageDraw.Draw(im),160,32,str(a)+'%',40,255,3,'rm')
  save('digits%d'%a,im)
if __name__=='__main__':main()
