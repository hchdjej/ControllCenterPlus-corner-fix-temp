import numpy as np, os,math,json,subprocess,base64
from PIL import Image,ImageFont,ImageDraw,ImageFilter
os.chdir(os.path.dirname(os.path.abspath(__file__)))
W,H=1080,1920
names=json.load(open('../edition/Prefs/Resources/Settings.json'))['GlowStyles'][0]['rows'][0]['values']
mottos=['Ba đuôi sáng lướt trên viền trắng ngọc.','Bảy sắc màu chuyển dần theo vòng sáng.','Hai dải xanh ngọc và tím đan vào nhau.','Hai ngôi sao bừng sáng khi gặp nhau.','Sao vàng và sao xanh lướt qua nền bụi bạc.','Hai lớp sóng tách đôi rồi gặp nhau ở đáy.','Cánh hoa nhỏ trôi theo từng đóa anh đào.']
acc=['d7eaff','ffaf79','6bffdd','fe96ca','ffd398','66e1ff','ffaccb']
rgb=lambda hx:np.array(list(bytes.fromhex(hx)),dtype='f')
def font(size,bold=True,kind='inter'):
 name={'inter':'Inter','manrope':'Manrope','dm-sans':'DMSans'}[kind]
 return ImageFont.truetype(os.environ.get('CCP_FONT_DIR','/usr/share/fonts/truetype/artifacts/'+kind)+'/'+name+('_700Bold' if bold else '_400Regular')+'.ttf',size)
def words(img,x,y,s,size,c='#ffffff',bold=True,anchor='lm',kind='inter',track=0):
 f=font(size,bold,kind); d=ImageDraw.Draw(img)
 if not track:d.text((x,y),s,fill=c,font=f,anchor=anchor)
 else:
  for char in s:
   d.text((x,y),char,fill=c,font=f,anchor=anchor)
   x+=f.getlength(char)+track
def svg(content):
 data=f'<svg xmlns="http://www.w3.org/2000/svg" width="{W*2}" height="{H*2}" viewBox="0 0 {W} {H}">'+content+'</svg>'
 js="""const sharp=require('sharp');let a=require("fs").readFileSync(0); sharp(a).resize(1080,1920).png().toFile('layer.png');"""
 subprocess.run(['node','-e',js],input=data.encode(),check=True)
 return Image.open('layer.png').convert('RGBA')
def circle(x,y,r,c):return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}"/>'
def group(x,y,scale,body):return f'<g transform="translate({x} {y}) scale({scale})">{body}</g>'
def line(x1,y1,x2,y2,c,w):return f'<path d="M{x1},{y1}L{x2},{y2}" stroke="{c}" stroke-width="{w}" stroke-linecap="round"/>'
def rect(x,y,w,h,r,c):return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{c}"/>'
def path(d,c):return f'<path d="{d}" fill="{c}"/>'
def stroke(d,c,w):return f'<path d="{d}" stroke="{c}" stroke-width="{w}" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
# All plate dimensions are in output pixels. Signs and icons are pure vector shapes.
panels=[(84,446,912,416,108),(84,928,442,678,58),(554,928,207,442,58),(789,928,207,442,58),(554,1398,207,208,58),(789,1398,207,208,58)]
overview=[(84,384+181*j,912,150,48) for j in range(7)]
def icons():
 moon=path('M 10 -50 A 51 51 0 1 0 47 21 A 41.6 41.6 0 0 1 10 -50','#cdb6ff')
 moon='<g transform="rotate(-16)">'+moon+'</g>'
 s=group(286,654,1.12,circle(0,0,91,'#675691')+circle(0,0,89,'#55447e')+moon)
 s+=group(877,654,1,stroke('M-8 -18 L10 0 -8 18','#aaa8cc',9))
 # battery with cap
 s+=group(179,1041,.94,'''<rect x="-41" y="-20" width="76" height="40" rx="10" fill="none" stroke="#ffda6e" stroke-width="4.2"/>
 <rect x="-35" y="-14" width="44" height="28" rx="5" fill="#ffda6e"/>
 <path d="M41 -8 C51 -6 51 6 41 8Z" fill="#ffda6e"/>''')
 # rotation lock
 s+=group(179,1267,.94,stroke('M -32 -12 A34 34 0 1 0 -15 -30','#ff7c8d',6)+path('M-27 -30 L-5 -45 L-5 -16Z','#ff7c8d')+rect(-15,-3,30,23,5,'#ff7c8d')+stroke('M-9 -5 V-10 A9 9 0 0 1 9 -10 V-5','#ff7c8d',5))
 s+=group(179,1493,.94,circle(0,0,36,'#f1f2ff')+circle(0,0,30,'#2a2e42')+path('M0 -24 A24 24 0 0 0 0 24Z','#f1f2ff'))
 for yy in [1154,1380]: s+=line(128,yy,482,yy,'#4d5066',1.4)
 # slider tracks
 for j,(x,y,w,h,r) in enumerate(panels[2:4]):
  at=[1082,1172][j]
  s+=f'<clipPath id="c{j}">'+rect(x,y,w,h,r,'white')+'</clipPath>'+f'<g clip-path="url(#c{j})">'+rect(x,at,w,h,0,'url(#fill)')+'</g>'
 sun=circle(0,0,22,'#424967')
 for i in range(8):
  u=math.pi*i/4
  sun+=line(30*math.cos(u),30*math.sin(u),39*math.cos(u),39*math.sin(u),'#424967',6)
 s+=group(658,1278,1.15,sun)
 s+=group(893,1278,1.06,path('M-40 -9 Q-40 -14 -35 -14 H-24 L-5 -30 Q2 -35 2 -26 V26 Q2 35 -5 30 L-24 14 H-35 Q-40 14 -40 9Z','#424967')+''.join(stroke('M%d %d Q%d 0 %d %d'%(x,-y,x+y*.8,x,y),'#424967',6) for x,y in [(13,10),(22,19),(31,28)]))
 s+=group(658,1502,1.07,rect(-23,-48,46,10,4,'white')+path('M-23 -34 H23 Q23 -24 18 -19 Q13 -13 13 -6 V37 Q13 46 6 46 H-6 Q-13 46 -13 37 V-6 Q-13 -13 -18 -19 Q-23 -24 -23 -34Z','white')+rect(-7,-10,14,25,7,'#363c5e')+circle(0,-3,5,'#ffffff'))
 s+=group(893,1502,1.06,rect(-47,-28,94,63,14,'white')+path('M-25 -25 L-17 -37 Q-15 -41 -11 -41 H11 Q15 -41 17 -37 L25 -25Z','white')+circle(0,3,23,'#2a324f')+circle(0,3,18,'white')+circle(0,3,14,'#303a53')+circle(32,-16,4.2,'#303a53'))
 return s
def plate(full):
 tiles=overview if full else panels
 # frosted surface with a fine specular rim
 a='''<defs><linearGradient id="fill" gradientTransform="rotate(90 .5 .5)"><stop stop-color="#f3f5ff"/><stop offset="1" stop-color="#cedaf4"/></linearGradient>
 <linearGradient id="glass" x1="0%" x2="90%" y1="0%" y2="100%"><stop stop-color="#e2f6ff" stop-opacity=".18"/><stop offset=".4" stop-color="#d4ddff" stop-opacity=".08"/><stop offset="1" stop-color="#ded6ff" stop-opacity=".05"/></linearGradient>
 <linearGradient id="edge" x1="10%" x2="65%" y1="0%" y2="100%"><stop stop-color="#e3f4ff" stop-opacity=".45"/><stop offset=".46" stop-color="#f8faff" stop-opacity=".13"/><stop offset="1" stop-color="#b8b7ff" stop-opacity=".27"/></linearGradient></defs>'''
 for x,y,w,h,r in tiles:
  a+=f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="#0c1020" opacity=".77"/>'
  a+=f'<rect x="{x+1}" y="{y+1}" width="{w-2}" height="{h-2}" rx="{r-1}" fill="url(#glass)" stroke="url(#edge)" stroke-width="1.8"/>'
 if not full:a+=icons()
 else:
  for i,(_,y,_,h,_) in enumerate(tiles):
   x=896;v=y+75;c='#'+acc[i]
   # an individual monogram for each optical effect
   def star(px,py,r,color):
    return group(px,py,r/25,path('M0 -25 Q2 -3 20 0 Q2 3 0 25 Q-2 3 -20 0 Q-2 -3 0 -25',color))
   if i==0:q=''.join(circle(x+(j-1)*27,v,7+j*2,c) for j in range(3))
   if i==1:q=''.join(line(x-36+12*j,v-k,x-36+12*j,v+k,co,8) for j,(k,co) in enumerate(zip([11,17,23,28,23,17,11],['#ff4779','#ff952c','#fff875','#67ffc9','#26c7ff','#687aff','#cf6bff'])))
   if i==2:q=''.join(stroke('M-39 10 Q-10 -31 9 -8 Q26 10 39 -14',co,5).replace('<path ',f'<path transform="translate({x},{v+j*12-11})" ') for j,co in enumerate(['#86ffdf','#70ccff','#d6adff']))
   if i==3:q=star(x-15,v+4,32,'#7befff')+star(x+20,v-10,21,'#ff99cb')
   if i==4:q=''.join(group(x+u,v+z,1,path('M-5 -5 L37 -25 L4 5 Z',co)+circle(0,0,6,co)) for u,z,co in [(-35,-1,'#bcdbff'),(-10,13,'#ffe5a2'),(15,19,'#9ecfff')])
   if i==5:q=group(x,v,1,''.join(stroke(f'M-39 {j} q10 -10 20 0 t20 0 t20 0 t20 0',co,5.5) for j,co in zip([-14,2,18],['#defaff','#7aeaff','#69a8ff'])))
   if i==6:q=group(x,v,1,''.join(f'<path transform="rotate({i*72})" d="M0 0 C-31 -32 -5 -39 0 -28 C5 -39 31 -32 0 0" fill="#ffb4d2"/>' for i in range(5))+circle(0,0,7,'#ffcb66'))
   a+=q
 im=svg(a)
 if full:
  for i,(x,y,w,h,r) in enumerate(tiles):
   words(im,146,y+h/2,f'{i+1:02}',32,'#'+acc[i],False)
   words(im,238,y+h/2-1,names[i],47,'white',True,track=-1)
 else:
  words(im,439,650,'Tập trung',72,'#ffffff',True,track=-2)
  for i,label in enumerate(['Nguồn điện thấp','Khóa xoay','Chế độ tối']):
   words(im,246,1040+226*i,label,30 if i==0 else 34,'#f8f9ff',True,track=-.8)
 return im
def backdrop(i):
 # curved sheets of luminous glass, tangential highlights and soft caustics
 y,x=np.mgrid[0:H,0:W].astype('f');x/=W;y/=H
 a,b=[('7183fa','a771e5'),('71a4fd','9498ce'),('765aff','fb6677'),('1be7ca','9953ff'),('558aff','ff42a4'),('558af7','ec9851'),('149de0','61e4ff'),('ee648f','b542af')][i]
 ac,bc=rgb(a),rgb(b)
 def color(v,k):return v[:,:,None]*k
 def spot(px,py,wx,wy):return np.exp(-((x-px)/wx)**2-((y-py)/wy)**2)
 img=rgb('060919')+color(.33*spot(1.04,.10,.5,.32)+.27*spot(-.12,.72,.55,.4),ac)+color(.30*spot(.91,.72,.53,.42)+.13*spot(-.05,.06,.5,.55),bc)
 # two sweeping optics at opposite diagonals
 for j in [0,1]:
  p,q=(x,y) if j==0 else (1-x,1-y)
  k=ac if j==0 else bc
  u=q-(.01+.49*(1-p)**1.8+.075*np.sin(5.3*p+1.7)+.102*j+.206)
  v=np.maximum(p-.08,0)**1.8
  img+=color(v*(.18*np.exp(-np.abs(u)*10)+.27*np.exp(-np.abs(u)*65)+.16*np.exp(-np.abs(u)*650))*(u<0),k)
  img+=color(v*(.14*np.exp(-np.abs(u)*42)+.20*np.exp(-np.abs(u)*970)),rgb('dcebff'))
  img+=color(v*(.06*np.cos(55*u+.7*p)**2)*np.exp(-np.abs(u)*15),k)
  img+=color(.17*spot(.15+.76*j,.49,.33,.19),k)
 grain=np.random.default_rng(7).normal(0,1.25,(H,W,1)).astype('f')
 return Image.fromarray(np.uint8(np.clip(img+grain,0,255)))
def make(i,pl,full=False,depth=3):
 img=backdrop(i)
 clear=img.copy()
 shadows=Image.new('L',(W,H),0); d=ImageDraw.Draw(shadows)
 for x,y,w,h,r in (overview if full else panels):
  d.rounded_rectangle((x,y+14,x+w,y+h+14),radius=r,fill=118)
 img.paste((0,0,13),(0,0,W,H),shadows.filter(ImageFilter.GaussianBlur(23)))
 img.paste(pl,(0,0),pl)
 logo=Image.open('../edition/Prefs/Resources/icon@3x.png').convert('RGBA')
 logo.thumbnail((65,65),Image.Resampling.LANCZOS)
 img.paste(logo,(84,76),logo)
 words(img,172,109,'ControllCenter Plus',37,track=-1)
 clear.paste(logo,(84,76),logo)
 words(clear,172,109,'ControllCenter Plus',37,track=-1)
 open('bg'+str(i)+'.rgb','wb').write(clear.tobytes())
 if full:
  words(img,996,109,'1.2.6-48',32,'#d7dafa',False,'rm')
  words(img,83,254,'7 kiểu viền sáng' if depth==0 else 'So sánh độ dày',88,track=-3)
 else:
  words(img,996,109,f'{i:02}   /   07',34,'#e7eaff',False,'rm')
  words(img,81,248,names[i-1],95,track=-3)
  words(img,85,352,mottos[i-1],39,'#e1e6ff',False,track=-.55)
 # a precise five-position indicator
 c='#'+(acc[i-1] if i else 'd2c5ff')
 if depth==0:
  words(img,86,1755,'Trung tâm điều khiển',38,'#f3f6ff',True,track=-1)
  words(img,996,1755,'Bản mô phỏng',34,'#c3c9eb',False,'rm')
 else:
  words(img,86,1755,'Độ dày viền',39,'#f6f7ff',True,track=-1)
  d=ImageDraw.Draw(img)
  for j in range(5):
   xx=570+96*j
   if j+1==depth:
    d.ellipse((xx-38,1756-38,xx+38,1756+38),fill=c)
   words(img,xx,1753,str(j+1),35,'#101523' if j+1==depth else '#c0c6df',True,'mm')
 d=ImageDraw.Draw(img)
 for j in range(7):
  x=84+132*j
  d.rounded_rectangle((x,1840,x+118,1845),radius=2,fill='#'+acc[j] if (full or j<i-1) else '#484e70')
 name='i' if depth==0 else ('d'+str(depth) if full else 's'+str(i))
 open(name+'.rgb','wb').write(img.tobytes())
 img.resize((540,960),Image.Resampling.LANCZOS).save(name+'.png')
if __name__=='__main__':
 pl=plate(False);fo=plate(True)
 for i in [3,1,2,4,5,6,7]:make(i,pl)
 for j in [0,3,1,2,4,5]:make(0,fo,True,j)
