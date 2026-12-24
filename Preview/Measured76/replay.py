"""Visual comparison driven by samples.py. python3 replay.py input.wav levels.txt trace.mp4"""
from pathlib import Path
import sys,subprocess,math
from PIL import Image, ImageDraw
import numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'Background73'))
from render import land,grad,box,dot,line,poly,txt,buttons,paste,xy,easy,mint,white,muted,art
audio,trace,out=sys.argv[1:4]
values=[list(map(float,row.split())) for row in Path(trace).read_text().splitlines()]
if len(values)<351: raise ValueError('Choose a WAV of at least 11.7 seconds for this demonstration')
values=values[:351]
levels=np.array([row[92+int(row[2])] for row in values])
background=grad(390,750,['0d2634','171931','0a1020'])
pink='#ff9b9e';cold='#a8c9ff'
def tile(i):
    row=values[i];n=int(row[2]);large=bool(row[1])
    cx,cy,side,lx,ly,fs,sx,sy,length,ty,by,step,stack,band,vol,dev=row[3:19]
    ring=row[19:91];bars=row[91:91+n]
    bounds,energy,live=row[91+n:94+n]
    particles=row[94+n:]
    assert len(particles)%3==0
    assert len(bars)==n
    t=i/30
    w,h=(350,282) if large else (263,162)
    a=land(t,0,w,h)
    a=Image.blend(a,Image.new('RGB',a.size,'#060920'),.38)
    d=ImageDraw.Draw(a)
    rad=side*.5
    for j,z in enumerate(ring):
        theta=j*math.tau/72-math.pi/2
        u,v=math.cos(theta),math.sin(theta)
        r=side*32.75/64;end=side*z/64
        line(d,[cx+r*u,cy+r*v,cx+end*u,cy+end*v],mint,1.45)
        dot(d,cx+end*u,cy+end*v,.68,mint)
    edge=round(2*rad)
    cover=art.resize(xy(edge,edge))
    paste(a,cover,cx-edge/2,cy-edge/2,edge/2)
    fd=ImageDraw.Draw(a,"RGBA")
    for k in range(0,len(particles),3):
        x,y,alpha=particles[k:k+3]
        dot(fd,x,y,2.6,(120,255,230,round(69*alpha)))
        dot(fd,x,y,1.25,(240,255,224,round(245*alpha)))
    if large:
        badge=max(16.,22*bounds/76.)
        bx,byy=cx+bounds*.5-.59*badge,cy+bounds*.5-.59*badge
        box(d,bx,byy,badge,badge,badge*.24,'#ec5162')
        txt(d,bx+badge/2,byy+badge/2,'♪',14,white,1,'mm')
        dot(d,307,cy,16,'#49617f')
        for r in (6,10):d.arc(xy(307-r,cy-2-r,307+r,cy-2+r),138,402,white,2)
        poly(d,[301,cy+8,313,cy+8,307,cy+1],white)
        txt(d,lx,dev,'iPhone',11,cold,1)
        box(d,50,vol-3.5,250,7,3,'#6b708c')
        box(d,50,vol-3.5,120,7,3,white)
        for x in (22,316):poly(d,[x,vol-2,x+4,vol-2,x+10,vol-8,x+10,vol+8,x+4,vol+3,x,vol+3],white)
        for r in (5,9):d.arc(xy(326-r,vol-r,326+r,vol+r),-55,55,white,2)
    txt(d,lx,ly-fs*.62,'Music Plus',fs,white,1,limit=148)
    txt(d,lx,ly+fs*.61,'Bản thu của bạn',fs-1.2,'#dee4ef',limit=148)
    for j,value in enumerate(bars):
        x=sx-(n-1)*3+6*j;hh=max(1,value*band/32)
        box(d,x-1.5,sy-10-hh,3,hh,1.4,pink)
    bar=sx-length/2;progress=length*(t/11.7)
    box(d,bar,sy-2.25,length,4.5,2,'#777289');box(d,bar,sy-2.25,progress,4.5,2,pink)
    dot(d,bar+progress,sy,5.5,white)
    for j,seconds in enumerate([int(t),math.ceil(11.7-t)]):
        x=(bar if j==0 else bar+length) if stack else (26 if j==0 else w-26)
        txt(d,x,ty,('−' if j else '')+f'{seconds//60}:{seconds%60:02}',10.5,white,0,(('lm' if not j else 'rm') if stack else 'mm'))
    buttons(d,w/2,by,step)
    return a
def stage(i):
    im=background.copy()
    a=tile(i);big=bool(values[i][1])
    paste(im,a,20 if big else 63.5,163 if big else 222,31 if big else 22)
    d=ImageDraw.Draw(im)
    if big:
        box(d,62,460,266,48,24,'#2b364d')
        txt(d,195,484,'Điều khiển loa & TV khác',14,white,1,'mm')
    txt(d,195,139,('MỞ RỘNG' if big else 'THU GỌN')+f'    /    {int(values[i][2])} CỘT    /    BÌA {values[i][5]:.1f} PT'.replace('.',','),11,cold,1,'mm')
    return im
def frame(i):
    im=stage(i)
    for cut in (105,247):
        if cut<=i<cut+5:im=Image.blend(stage(cut-1),im,easy((i-cut+1)/5))
    d=ImageDraw.Draw(im)
    txt(d,21,31,'MÔ PHỎNG    /    BẢN 1.2.6-76',11,mint,1)
    txt(d,369,31,f'{i/30:05.2f} s',12,white,1,'rm')
    txt(d,20,72,'Nhịp quanh bìa album',27,white,1)
    txt(d,21,102,'Vòng nhịp, hạt và phổ âm khi quay màn hình',13,muted)
    box(d,20,535,350,134,16,'#172336','#304159')
    txt(d,35,559,'Mức âm điều khiển hạt',14,white,1)
    txt(d,355,559,('%.0f'%(100*levels[i]))+'%',13,mint,1,'rm')
    x=36+318*i/(len(levels)-1)
    for y in (584,609,634):line(d,[36,y,354,y],'#32415a',.5)
    path=[]
    for j,v in enumerate(levels):path.extend((36+318*j/(len(levels)-1),634-v*50))
    line(d,path,'#58607b',1)
    if i:line(d,path[:2*i+2],mint,1.5)
    line(d,[x,583,x,635],mint,.5);dot(d,x,path[2*i+1],3,mint)
    txt(d,36,650,'0 s',10,muted);txt(d,354,650,'11,7 s',10,muted,0,'rm')
    txt(d,195,697,'Dạng sóng mô phỏng từ âm thanh trong bản ghi.',13,white,0,'mm')
    txt(d,195,718,'Giao diện minh hoạ, chưa đo trên iPhone.',12,muted,0,'mm')
    return im
if out.endswith('.jpg'):
    sheet=Image.new('RGB',(780,750))
    for j,i in enumerate([78,168]):sheet.paste(frame(i).resize((390,750)),(390*j,0))
    sheet.save(out,quality=93)
else:
    proc=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','780x1500','-framerate','30','-i','-','-i',audio,'-map','0:v','-map','1:a','-t',str(len(values)/30),'-c:v','libx264','-threads','3','-crf','16','-preset','veryfast','-pix_fmt','yuv420p','-c:a','aac','-b:a','96k','-movflags','+faststart',out],stdin=subprocess.PIPE)
    for n in range(len(values)):proc.stdin.write(frame(n).tobytes())
    proc.stdin.close();sys.exit(proc.wait())
