"""Illustrative animation. Run python3 render.py demo.mp4 with Pillow, numpy, cc and ffmpeg."""
import math, random, subprocess, ctypes, tempfile, functools, sys, json
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont,ImageOps
import numpy as np
root=Path(__file__).resolve().parents[2]
items=json.loads((root/'Prefs/Resources/Settings.json').read_text())['MusicPlus'][0]['rows']
with tempfile.TemporaryDirectory() as td:
    so=td+'/layout.so'
    subprocess.run(['cc','-shared','-fPIC','-I'+str(root/'Common'),'-x','c','-','-o',so,'-lm'],input=b'''
#include "MusicExpanded.h"
#include <string.h>
void fit(int expanded,double *p) {
 CCPMusicValues v={.scale=.8,.font=13,.length=1,.spacing=44};
 CCPMusicFrames a=expanded?CCPMExpandFit(350,345).music:CCPMusicFit(350,174,v);
 memcpy(p,&a,sizeof a);
}''',check=True)
    lib=ctypes.CDLL(so)
    def fit(b):
        p=(ctypes.c_double*15)()
        lib.fit(b,p)
        return tuple(p)
    layouts=[fit(0),fit(1)]
S=2
W,H=390,726
R=functools.lru_cache(None)
mint='#67eed4';muted='#b3bcd1';white='#f6f8ff';blue='#66b0ff';red='#ff6472'
def xy(*a):return tuple(round(x*S) for x in a)
def box(d,x,y,w,h,r,c,edge=None,size=1):
    if w<=0 or h<=0:return
    d.rounded_rectangle(xy(x,y,x+w,y+h),round(r*S),fill=c,outline=edge,width=round(size*S))
def dot(d,x,y,r,c,edge=None,l=1):
    d.ellipse(xy(x-r,y-r,x+r,y+r),fill=c,outline=edge,width=round(l*S))
def line(d,p,c,l=1):d.line(xy(*p),fill=c,width=round(S*l),joint='curve')
def poly(d,p,c):d.polygon(xy(*p),c)
@R
def font(n,b):
    fam='Inter_700Bold' if b else 'Inter_400Regular'
    f=Path('/usr/share/fonts/truetype/artifacts/inter/'+fam+'.ttf')
    return ImageFont.truetype(str(f) if f.exists() else ('DejaVuSans-Bold.ttf' if b else 'DejaVuSans.ttf'),n)
def txt(d,x,y,s,n=14,c=white,b=0,a='lm',limit=346):
    f=font(round(n*S),b)
    while f.getlength(s)>limit*S and n>8:
        n-=.5;f=font(round(n*S),b)
    d.text(xy(x,y),s,font=f,anchor=a,fill=c)
def clamp(x):return min(1,max(0,x))
def easy(x):
    x=clamp(x);return x*x*(3-2*x)
def blend(a,b,r):return tuple(int(x*(1-r)+y*r) for x,y in zip(a,b))
def grad(w,h,colors):
    pal=np.array([list(bytes.fromhex(k)) for k in colors])
    rgb=np.array([np.interp(np.linspace(0,len(pal)-1,h*S),np.arange(len(pal)),a) for a in pal.T]).T
    return Image.fromarray(np.repeat(rgb[:,None].astype('uint8'),w*S,1))
@R
def mask(w,h,r):
    m=Image.new('L',xy(w,h));box(ImageDraw.Draw(m),0,0,w,h,r,255);return m
def paste(im,v,x,y,r):
    im.paste(v,xy(x,y),mask(v.width//S,v.height//S,r))
@R
def sky(k):
    cols=[['13183a','573c90','db6596','ffb277','c55389','31214e','101933'],['051e38','09588a','49c8c7','dcf4c6','279897','053657','07172f'],['351540','97365f','eb5e46','ffce66','e07832','61263b','211533']][k]
    v=grad(500,282,cols);d=ImageDraw.Draw(v,'RGBA')
    rnd=random.Random(28+k);cx=(335,222,268)[k];cy=117
    for i in range(122):
        x=rnd.randrange(500);y=rnd.randrange(100)
        dot(d,x,y,rnd.uniform(.2,.85),(252,238,217,rnd.randint(50,215)))
    for rad in range(78,19,-2):dot(d,cx,cy,rad,(255,205,142,6))
    dot(d,cx,cy,19,['#fff2ba','#d2fffe','#fff4d0'][k])
    for j in range(4):
        pts=[0,166]
        for x in range(501):
            y=126+j*11-abs(x-cx)*.165-9*math.sin(x*.036+2*j+k)-4*math.sin(x*.093+j)-1.8*math.sin(x*.17+4*j)-rnd.uniform(0,1)
            pts.extend((x,min(y,164)))
        poly(d,pts+[500,166],[(90,52,105,125),(47,43,90,165),(23,31,69,210),(12,23,53,248)][j])
    for i in range(860):
        y=rnd.uniform(167,280);x=rnd.uniform(0,500)
        line(d,[x,y,x+rnd.uniform(1,24),y],(254,219,254,rnd.randint(8,45)),.5)
    for n in (0,1):
        def side(x):return 500-x if n else x
        edge=152 if n else 201
        poly(d,[side(0),159,side(edge),222,side(260),282,side(0),282],'#0a1631')
        for i in range(106):
            x=rnd.uniform(1,edge);y=159+x*63/edge;h=rnd.uniform(7,60)*(1-x/edge)+6
            for j in range(4):
                w=h*(.06+.035*j);top=y-h+j*h*.19
                poly(d,[side(x),top,side(x-w),top+h*.45,side(x+w),top+h*.45],'#0a1631')
    return v
def land(t,k=0,w=350,h=174):
    v=sky(k).copy();d=ImageDraw.Draw(v,'RGBA')
    cx=(335,222,268)[k]
    for i in range(96):
        y=166+i*.85;x=cx+math.sin(i*515.8+t*2)*(.21*i+7);r=(.3+.7*math.sin(i*34+t*1.9)**2)*(19+i*.22)
        line(d,[x-r,y,x+r,y],(255,235,176,int((1-i/96)*130+15)),.75)
    for j in range(8):
        x=148+j*16+28*math.sin(t*.36+j*.05);y=84-5*j+12*math.sin(j*14+t*.5)
        f=2.7*math.cos(t*4+j)
        line(d,[x-4,y-f,x,y,x+4,y-f],(18,27,56,225),1)
    for j in range(38):
        x=(27*j+7*t)%500;y=170+90*math.sin(t*.38+9.7*j)
        dot(d,x,y,1+math.sin(t*2+j)*.45,(252,236,188,int(125+108*math.sin(t*2+j))))
    return ImageOps.fit(v,xy(w,h),method=Image.Resampling.BILINEAR,centering=(.52+.075*math.sin(t*.52),.51))
base=grad(W,H,['111d32','11172b','080e1b'])
art=land(0,1,90,90)
def buttons(d,x,y,s,pause=True):
    for sign in [-1,1]:
        u=x+sign*s
        for j in [-1,1]:
            a=u+j*5*sign
            poly(d,[a-5*sign,y-8,a-5*sign,y+8,a+6*sign,y],white)
    if pause:
        for j in [-1,1]:box(d,x+j*6-3.5,y-11,7,22,2,white)
    else:poly(d,[x-7,y-12,x-7,y+12,x+12,y],white)
def player(im,y,t,mode='new',opacity=1,paused=False,idle=False,low=False):
    big=mode=='big';w=350;h=282 if big else 174
    a=Image.new('RGB',xy(w,h),'#24293a')
    if opacity>0:
        b=land(t,0,w,h)
        if low:b=b.resize((410,round(h*410/w))).resize(xy(w,h))
        a=Image.blend(a,b,.87*opacity)
        a=Image.blend(a,Image.new('RGB',a.size,'#06091b'),.18)
    d=ImageDraw.Draw(a)
    cx,cy,side,lx,ly,lw,fs,sx,sy,length,ty,by,step,bs,stack=layouts[big] if mode!='ref' else (50,48,51,98,48,200,13,170,106,232,106,142,88,44,0)
    if idle:
        txt(d,175,61,'saoqiang',25,white,1,'mm')
    else:
        side=round(side)
        paste(a,art.resize(xy(side,side)),cx-side/2,cy-side/2,side*.19)
        if big:
            txt(d,lx,32,'iPhone',12,muted,1)
            dot(d,307,58,17,'#385283')
            for r in (6,10):d.arc(xy(307-r,56-r,307+r,56+r),138,402,white,2)
            poly(d,[301,66,313,66,307,59],white)
        txt(d,lx,ly-fs*.63,'Qua miền mây',fs,white,1,limit=lw)
        txt(d,lx,ly+fs*.65,'An Nhiên',fs-.5,'#e0e6f8',limit=lw)
        pos=42+int(t if not paused else 20)
        bar=sx-length/2;u=length*pos/216
        box(d,bar,sy-2.5,length,5,2,'#6b6885');box(d,bar,sy-2.5,u,5,2,white)
        dot(d,bar+u,sy,4,white)
        for j,k in enumerate([pos,216-pos]):
            x=(bar if j==0 else bar+length) if stack else (28 if j==0 else 321)
            txt(d,x,ty,('−' if j else '')+f'{k//60}:{k%60:02}',11,white,0,(('lm' if j==0 else 'rm') if stack else 'mm'))
    buttons(d,175,by,step,not paused and not idle)
    if big:
        box(d,50,244,250,7,3,'#727892');box(d,50,244,126,7,3,white)
        for x in (22,316):
            poly(d,[x,245,x+4,245,x+10,239,x+10,256,x+4,251,x,251],white)
        for r in (5,9):d.arc(xy(326-r,248-r,326+r,248+r),-55,55,white,2)
        d=ImageDraw.Draw(im);box(d,62,y+297,266,48,24,'#283347')
        txt(d,195,y+321,'Điều khiển loa & TV khác',14,white,1,'mm')
    paste(im,a,20,y,32 if big else 26)
def tap(d,x,y,t):
    if 0<t<.58:
        dot(d,x,y,9+23*easy(t/.58),None,blend((111,250,215),(68,127,157),t/.58),1.5)
        dot(d,x,y,6*math.sin(t/.58*math.pi),mint)
def toggle(d,y,r):
    box(d,302,y-14,48,28,14,blend((66,67,76),(47,199,111),r))
    dot(d,316+20*r,y,12,white)
def arrow(d,x,y,sign=1):
    line(d,[x-3*sign,y-5,x+2*sign,y,x-3*sign,y+5],'#91a5be',2)
def caption(d,a,b):
    txt(d,22,634,a,17,white,1)
    txt(d,22,662,b,13.5,muted)
def draw(t):
    im=base.copy();d=ImageDraw.Draw(im)
    stops=[0,3,6,15,20,26,31]
    i=max(j for j,cut in enumerate(stops[:-1]) if t>=cut);s=t-stops[i]
    txt(d,21,34,'MÔ PHỎNG   /   MUSIC PLUS',11,mint,1)
    txt(d,369,34,f'{i+1:02}   /   06',11,muted,1,'rm')
    txt(d,19,75,['Mục thứ 5','Bật nền riêng','Thư viện của bạn','Cùng một video nền','Khi có bài hát','Khi quay màn hình'][i],27,white,1)
    for j in range(6):
        x=21+59*j;box(d,x,699,52,3,2,'#2f3e55');r=clamp((t-stops[j])/(stops[j+1]-stops[j]))
        if r:box(d,x,699,max(3,r*52),3,2,mint)
    if i<3:
        box(d,12,119,366,472,25,'#06080e','#2b3548')
        arrow(d,35,151,-1)
        txt(d,195,151,['Trung Tâm Điều Khiển Music Plus','Video Nền Music Plus','Chọn Hình Nền'][i],15,white,1,'mm',290)
        line(d,[13,180,377,180],'#222431',.5)
    if i==0:
        box(d,23,207,344,345,14,'#1c1d26')
        for j,item in enumerate(items):
            y=207+j*69
            if j==4:box(d,23,y,344,69,13,'#173137',mint)
            txt(d,39,y+25,item['title'],15.5,white,j==4)
            txt(d,39,y+47,item['note'],11.7,mint if j==4 else muted,limit=286)
            arrow(d,347,y+35)
            if j<3:line(d,[39,y+69,367,y+69],'#35353e',.5)
        tap(d,334,516,s-2.32)
        caption(d,'Video Nền Music Plus','Mở mục ngay dưới Thông Tin Và Lời Bài Hát.')
    if i==1:
        r=easy((s-.52)/.3);y=322+r*59
        txt(d,39,226,'VIDEO NỀN',12,muted)
        box(d,23,244,344,104+r*59,14,'#1c1d26')
        txt(d,39,270,'Tuỳ Chỉnh Nền',15.5);toggle(d,270,r)
        line(d,[39,296,367,296],'#383b4a',.5)
        if r>.75:
            txt(d,39,314,'Chọn Hình Nền',15.5)
            txt(d,39,337,'Chọn Ảnh Hoặc Video',12,muted);arrow(d,347,325)
            line(d,[39,355,367,355],'#383b4a',.5)
        txt(d,39,y,'Ẩn Nền Khi Có Bài Hát',15.5);toggle(d,y,0)
        txt(d,37,y+50,'Khi bật ẩn nền, nền chỉ hiện lúc ô nhạc trống.',12,muted)
        txt(d,37,y+68,'Bài hát đang tạm dừng vẫn được tính là có bài hát.',12,muted)
        tap(d,328,270,s-.39);tap(d,345,326,s-2.34)
        caption(d,'Bật Tuỳ Chỉnh Nền','Dòng Chọn Hình Nền xuất hiện bên dưới.')
    if i==2:
        s*=2/3
        txt(d,359,151,'Thêm',15,blue,0,'rm')
        if s<.92:
            txt(d,195,339,'Chưa có ảnh hoặc video',15,muted,0,'mm')
            txt(d,195,364,'Nhấn Thêm để chọn từ Album.',14,muted,0,'mm')
        else:
            for j,name in enumerate(['Hồ chiều.mp4' if s<4.4 else 'Mây tím.mp4','Vịnh xanh.jpg','Nắng hạ.jpg']):
                x=23+118*j
                paste(im,land(0,j,108,108),x,197,10)
                txt(d,x+54,322,name,11,white,0,'mm',108)
            dot(d,114,214,10,'#197cfc',white);line(d,[109,214,113,218,119,210],white,2)
            box(d,30,280,24,19,5,'#152032')
            box(d,34,285,10,9,2,white);poly(d,[45,288,50,285,50,294,45,291],white)
        line(d,[14,534,376,534],'#373a48',.5)
        for j,a in enumerate(['Xem Trước','Đổi Tên','Xoá']):
            txt(d,75+j*120,560,a,14.5,muted if s<.92 else (red if j==2 else blue),0,'mm')
        tap(d,342,151,s-.34);tap(d,75,560,s-1.5);tap(d,195,560,s-3.1);tap(d,315,560,s-4.55)
        if 1.92<=s<3.08:
            paste(im,land(t,0,338,190),26,342,8)
            box(d,44,510,300,3,1,'#65667e');box(d,44,510,100*(s-1.92),3,1,white)
        if 3.51<s<4.4 or s>=5:
            rename=s<4.4
            box(d,48,333,294,149,16,'#272835','#414556')
            txt(d,195,359,'Đổi tên' if rename else 'Xóa khỏi thư viện?',15,white,1,'mm')
            if rename:
                box(d,63,382,264,32,5,'#14151f');txt(d,76,398,'Mây tím',14)
            else:
                txt(d,195,389,'Xoá nền này khỏi Music Plus?',13,white,0,'mm')
                txt(d,195,409,'Bản gốc trong Album vẫn được giữ.',13,white,0,'mm')
            line(d,[48,434,342,434],'#464758');line(d,[195,434,195,482],'#464758')
            txt(d,121,458,'Hủy',15,blue,1,'mm');txt(d,268,458,'Lưu' if rename else 'Xóa',15,blue if rename else red,0,'mm')
            tap(d,268 if rename else 121,458,s-(4.02 if rename else 5.53))
        if s<3.1:caption(d,'Thêm ảnh hoặc video từ Album','Tệp đầu tiên nhập thành công được chọn sẵn.')
        else:caption(d,'Quản lý bản sao riêng','Đổi tên hoặc xoá không ảnh hưởng bản gốc.')
    if i==3:
        for j,label in enumerate(['FlexMusic R6','Music Plus  ·  1.2.6-73']):
            txt(d,22,123+j*246,label,15,mint if j else white,1)
            txt(d,368,123+j*246,'TÍCH HỢP' if j else 'THAM CHIẾU',10,muted,1,'rm')
            player(im,146+j*246,t,'new' if j else 'ref')
        caption(d,'Video lặp lại và không phát tiếng','Ảnh bìa, hai dòng chữ và nút nhạc nằm trên nền.')
    if i==4:
        r=easy((s-.93)/.25);idle=s>=3.6
        box(d,20,133,350,57,15,'#202637')
        txt(d,37,161,'Ẩn Nền Khi Có Bài Hát',16);toggle(d,161,r);tap(d,327,161,s-.74)
        txt(d,22,265,'Ô NHẠC TRỐNG' if idle else 'ĐANG TẠM DỪNG',12,mint,1)
        player(im,290,20+s,opacity=easy((s-3.6)/.25) if idle else 1-r,paused=True,idle=idle)
        txt(d,195,512,'Nền hiện lại' if idle else ('Đã ẩn nền' if r else 'Đang hiện nền'),19,white,1,'mm')
        caption(d,'Tạm dừng vẫn tính là có bài hát','Khi ô nhạc trống, nền đã chọn tự hiện lại.')
    if i==5:
        capture=s>1.3
        txt(d,22,149,'BẢNG NHẤN GIỮ',12,mint,1)
        if capture:
            dot(d,253,149,8,None,red,1.5);dot(d,253,149,4,red)
            txt(d,369,149,'Đang ghi hình',13,white,1,'rm')
        player(im,185,t,'big',low=capture)
        txt(d,195,572,'Bản nhẹ khi có sẵn' if capture else 'Bản thường',16,mint,1,'mm')
        caption(d,'Nền dừng khi đóng Trung tâm điều khiển','Minh hoạ logic hiển thị, chưa đo FPS hay pin trên máy.')
    return im
if __name__=='__main__':
    if sys.argv[1]=='sample':
        sheet=Image.new('RGB',(3*W,2*H))
        for i,t in enumerate([2.6,5,7.3,14,19.5,26]):
            sheet.paste(draw(t).resize((W,H)),(i%3*W,i//3*H))
        sheet.save(sys.argv[2])
    else:
        proc=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','780x1452','-framerate','30','-i','-','-an','-c:v','libx264','-threads','4','-crf','16','-preset','veryfast','-pix_fmt','yuv420p','-movflags','+faststart',sys.argv[1]],stdin=subprocess.PIPE)
        for n in range(930):
            t=n/30;im=draw(t)
            for cut in [3,6,15,20,26]:
                if cut<=t<cut+.23:im=Image.blend(draw(cut-.01),im,easy((t-cut)/.23))
            proc.stdin.write(im.tobytes())
        proc.stdin.close();sys.exit(proc.wait())
