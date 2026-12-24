"""Run with python3 render.py IMG_2327.MOV demo.mp4
Pillow, NumPy, g++, ffmpeg and Inter required. Rendering compares original
crops to illustrative UIKit motion, never a recording of the rebuilt DEB."""
from PIL import Image,ImageDraw,ImageFont
import subprocess as sp,ctypes as ct,math,os,sys,tempfile,pathlib,functools
import numpy as np
Path=pathlib.Path
root=Path(__file__).resolve().parents[2]
video=Path(sys.argv[1]).resolve()
out=Path(sys.argv[2]).resolve()
work=tempfile.TemporaryDirectory()
wd=Path(work.name)
(wd/'edition').symlink_to(root,target_is_directory=True)
(wd/'run').mkdir()
cpp=(root/'Preview/Glow48/render.cpp').read_text().split('struct Scene')[0]
cpp=cpp.replace('W=1080,H=1920','W=886,H=800')
cpp+="""
#include "../edition/Common/Surface55.h"
static vector<Tile> tiles;
extern "C" void reset(){tiles.clear();}
extern "C" void add(int x,int y,int w,int h,int r,double phase){
    assert(x>=0 && y>=0 && x+w<=W && y+h<=H);
    tiles.emplace_back(Rect{x,y,w,h,r,2.0f,(float)phase},CCGAurora,2);
}
extern "C" void draw(unsigned char *buf,double t){
    Frame b(N);memcpy(b.data(),buf,W*584*3);
    for(const auto& tile:tiles)tile.draw(b,t);
    memcpy(buf,b.data(),W*584*3);
}
extern "C" double edge(double delta){return CCGEdge55(delta,850);}
extern "C" double glow(double p){return CCGVisibility(p);}
"""
(wd/'run/paint.cpp').write_text(cpp)
sp.run(['g++','-std=c++17','-O3','-shared','-fPIC','paint.cpp','-o','paint.so'],cwd=wd/'run',check=True)
paint=ct.CDLL(str(wd/'run/paint.so'))
paint.draw.argtypes=[ct.c_void_p,ct.c_double]
paint.add.argtypes=[ct.c_int]*5+[ct.c_double]
for f in (paint.edge,paint.glow):
    f.argtypes=[ct.c_double];f.restype=ct.c_double
fps=60; W,H=864,1536; w,h=886,584
def clamp(t):return max(0,min(1,t))
def smooth(t):
    t=clamp(t);return t*t*(3-2*t)
def mix(a,b,f):return a+(b-a)*f
def coord(r,s,p):return tuple(round(mix(a,b,p)) for a,b in zip(r,s))
def grab(start,y,duration=1/60):
    raw=sp.check_output(['ffmpeg','-loglevel','error','-threads','2','-ss',str(start),'-i',str(video),'-an','-filter_threads','1','-vf',f'crop={w}:{h}:0:{y},fps=60','-frames:v',str(round(duration*fps)),'-pix_fmt','rgb24','-f','rawvideo','-'])
    return [Image.frombytes('RGB',(w,h),raw[j:j+w*h*3]) for j in range(0,len(raw),w*h*3)]
@functools.lru_cache(None)
def font(size,weight=500):
    names={400:'Regular',500:'Medium',600:'SemiBold',700:'Bold'}
    path=Path(os.getenv('INTER_DIR','/usr/share/fonts/truetype/artifacts/inter'))/f'Inter_{weight}{names[weight]}.ttf'
    if not path.exists():path=Path(sp.check_output(['fc-match','-f','%{file}','Inter:style='+names[weight]],text=True))
    return ImageFont.truetype(str(path),size)
def txt(d,x,y,t,size,fill='#f0f3fa',bold=500,anchor='lm'):
    ft=font(size,bold)
    assert d.textlength(t,font=ft)<=W-58,t
    d.text((x,y),t,font=ft,fill=fill,anchor=anchor)
def rounded(size,r):
    m=Image.new('L',size,0)
    ImageDraw.Draw(m).rounded_rectangle((0,0,size[0]-1,size[1]-1),r,fill=255)
    return m
def movingRim(im,t,a):
    if a<=0:return im
    raw=np.array(im,dtype=np.uint8,copy=True)
    paint.draw(raw.ctypes.data,t)
    lit=Image.fromarray(raw)
    return lit if a>=1 else Image.blend(im,lit,a)
def circle(im,x,y,r):
    b=im.crop((x-r,y-r,x+r,y+r)).convert('RGBA')
    b.putalpha(rounded(b.size,r));return b
# Use only the provided clip. No faces, status bar or personal notifications
# appear in the crops. The six button sprites come from the expanded sheet.
sprites=[]
for row in range(3):
    snap=grab(7.33,460+row*272)[0]
    for x in (268,619):sprites.append(circle(snap,x,189,61))
V=[(78,26,156,538,77),(270,26,348,538,90),(654,26,156,156,78),(654,218,156,156,78),(654,410,156,156,78)]
R=[(78,26,732,156,78),(78,218,348,538,90),(462,218,156,156,78),(654,218,156,156,78),(462,410,348,156,77)]
X=[(78,102,348,156,76),(462,102,348,156,76)]+[(78+i*192,294,156,156,78) for i in range(4)]+[(78,486,156,156,78)]
def base(vertical=False,exit=False):
    paint.reset()
    tiles=X if exit else V if vertical else R
    clean=Image.new('RGB',(w,h),'#28282b')
    sample=grab(11.26 if vertical else 8.15,1000 if exit else 310)[0]
    for i,(x,y,a,b,r) in enumerate(tiles):
        if y+b<=800:paint.add(x,y,a,b,r,(i*.187+.34)%1)
        if i==0 and not exit:continue
        # Keep the real symbols and content, replacing the recorded rim.
        piece=Image.new('RGB',(a,b),'#131316')
        if y+b<=h or y<h:
            inside=sample.crop((x+7,y+7,x+a-7,min(h,y+b-7)))
            piece.paste(inside,(7,7),rounded(inside.size,max(r-7,1)))
        clean.paste(piece,(x,y),rounded((a,b),r))
    return clean
def patch(im,xy,alpha):
    if alpha<=0:return
    mask=xy[0].getchannel('A')
    if alpha<1:mask=mask.point(lambda n:round(n*alpha))
    im.paste(xy[0],xy[1],mask)
def panel(bg,vertical,p):
    # p=0 is compact, p=1 is the expanded sheet. The bodies and all the
    # controls are animated individually. These are illustrative timings.
    dark=Image.new('RGB',(w,h),(38,38,41))
    im=Image.blend(bg,dark,smooth((p-.02)/.84)) if p>0 else bg.copy()
    x,y,a,b,r=coord((V if vertical else R)[0],(77,179,732,943,92),p)
    ImageDraw.Draw(im).rounded_rectangle((x,y,x+a-1,y+b-1),radius=r,fill='#101012')
    positions={}
    for k in reversed(range(6)):
        c=(156,128+166*k) if vertical else (157+143*k,104)
        aim=(268+351*(k%2),339+272*(k//2))
        appear=k<(3 if vertical else 5)
        point=coord(c if appear else (x+a/2,y+b/2),aim,p) if appear else aim
        if not vertical and appear:
            # Separate the lower rows vertically before crossing columns.
            phase=smooth((p-.23)/.77) if k<2 else smooth((p-.54)/.46)
            point=(round(mix(c[0],aim[0],phase)),point[1])
        positions[k]=point
        u=1 if appear else smooth((p-.55)/.4)
        if not appear:
            u*=smooth(min(point[1]-y-60,y+b-point[1]-60,x+a-point[0]-60)/30)
        patch(im,(sprites[k],(point[0]-61,point[1]-61)),u)
    if p>.9:
        alpha=smooth((p-.90)/.09)
        d=ImageDraw.Draw(im,'RGBA')
        for k,t1,t2 in ((0,'Chế độ Máy bay','Tắt'),(1,'Dữ liệu Di động','Bật')):
            x,cy=positions[k]
            for j,t in enumerate((t1,t2)):
                d.text((x,cy+94+j*31),t,font=font(24,600 if not j else 400),anchor='mm',fill=(242,242,245,int(alpha*255)))
    return im
chapters=[
 ('Thu gọn hàng ngang','Cả năm nút trở về cùng lúc.','Bố cục 4 × 1',7.10,310,7.47,7.69),
 ('Thu gọn cột dọc','Nút dữ liệu di động giữ đúng vị trí giữa.','Bố cục 1 × 3',12.05,310,12.35,12.61),
 ('Mở rộng mô-đun','Ẩn viền trước khi phóng to bảng kết nối.','Mở rộng',11.24,310,11.58,11.77),
 ('Vuốt đóng bảng','Viền tắt theo cử chỉ, kể cả khi iOS báo đóng muộn.','Vuốt ra',8.32,1000,8.44,8.85),
 ('Kéo bảng trở lại','Viền chờ tín hiệu mở để tránh hiện trước nút.','Kéo vào',9.69,310,9.995,10.005)]
mint='#73ead1';off='#d1d9e7';dull='#96a6bd';warm='#ffc093'
def shell(i):
    title,caption,mode,*_=chapters[i]
    im=Image.new('RGB',(W,H),'#0c111b')
    d=ImageDraw.Draw(im)
    txt(d,38,52,'CONTROLLCENTER PLUS',23,mint,700)
    txt(d,826,52,'1.2.6-55',23,off,600,'rm')
    txt(d,36,117,title,50,'#f6f8fe',700)
    txt(d,38,173,caption,27,off)
    for y,col,lab in ((228,warm,'TRƯỚC    /    VIDEO GỐC'),(828,mint,'SAU    /    MÔ PHỎNG BẢN 55')):
        d.rounded_rectangle((38,y-11,45,y+11),radius=3,fill=col)
        txt(d,58,y,lab,22,col,700)
    txt(d,826,828,mode,22,off,600,'rm')
    for y in (257,857):d.rounded_rectangle((34,y-2,829,y+524),radius=28,outline='#36404e',width=2)
    txt(d,37,1430,'Phát chậm 4 lần',25,'#e9eef7',600)
    txt(d,826,1430,f'0{i+1}   /   05',24,mint,600,'rm')
    txt(d,37,1484,'Phần dưới minh họa chuyển động, chưa quay trên iPhone.',23,dull,400)
    return im
length=270
frameMask=rounded((792,522),26)
if 'CHECK' not in os.environ:
    enc=sp.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r','60','-i','-','-vcodec','libx264','-threads','4','-crf','17','-preset','veryfast','-pix_fmt','yuv420p','-movflags','+faststart','-metadata','title=ControllCenter Plus 1.2.6-55 • Gốc và mô phỏng',str(out)],stdin=sp.PIPE)
for i,(_,_,_,start,y,trigger,hold) in enumerate(chapters):
    print(i,flush=True)
    film=grab(start,y,.90)
    bg=base(i in (1,2,4),i==3)
    back=grab(9.54 if i==3 else 9.88,y)[0]
    compact=panel(bg,True,0) if i==4 else None
    card=shell(i)
    for n in (range(length) if 'CHECK' not in os.environ else (0,88,145,261)):
        # Hold the problem frame for 0.9 seconds, respecting source timestamps.
        x=n/60;raw=min(.90,x/4) if x<4*(hold-start) else (hold-start if x<4*(hold-start)+.9 else (x-.9)/4)
        t=start+raw
        before=film[min(len(film)-1,round(60*raw))]
        if i<3:
            p=smooth((t-trigger)/(.245 if i!=2 else .235))
            if i<2:p=1-p
            a=1-smooth(p/.32)
            after=movingRim(panel(bg,i>0,p),t,a)
        elif i==3:
            f=clamp((t-trigger)/.26)
            a=paint.edge(-195*f)
            after=Image.blend(movingRim(bg,t,a),back,smooth(f))
        else:
            f=clamp((t-trigger-.035)/.265)
            after=Image.blend(back,movingRim(compact,t,paint.glow(f)),smooth(f))
        canvas=card.copy();d=ImageDraw.Draw(canvas)
        txt(d,826,228,(f'{t:.2f} s').replace('.',','),23,off,600,'rm')
        for piece,yy in ((before,257),(after,857)):
            canvas.paste(piece.resize((792,522),Image.Resampling.BILINEAR),(36,yy),frameMask)
        for seg in range(5):
            l=36+seg*160
            d.rounded_rectangle((l,1392,l+150,1397),3,fill=mint if seg<i else '#303d50')
            if i==seg:d.rounded_rectangle((l,1392,l+max(4,int(n/269*150)),1397),3,fill=mint)
        if 'CHECK' in os.environ:
            canvas.resize((432,768)).save(out.parent/f'show{i}_{n}.png')
        else:enc.stdin.write(canvas.tobytes())
if 'CHECK' not in os.environ:
    enc.stdin.close();assert enc.wait()==0
