"""15 s silent comparison of two traces. Only the drawing is illustrative.
python3 Preview/Cell56/render.py output.mp4 [still]
Needs g++, Pillow, numpy, ffmpeg and regular / bold Inter (or DejaVu Sans).
"""
import ctypes as ct, subprocess as sp, os, sys, tempfile
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageChops
from functools import lru_cache
from math import sin,cos,pi
root=Path(__file__).resolve().parent
W,H=900,1440
dark=(12,19,33)
mint='#7CF4CF'
white='#F5F8FF'
ash='#B3C3DC'
blue='#83B4FF'
amber='#FFBC8D'
xs=(237,663)
fonts=Path(os.getenv('INTER_DIR','/usr/share/fonts/truetype/artifacts/inter'))
@lru_cache(None)
def font(n,b):
    p=fonts/('Inter_700Bold.ttf' if b else 'Inter_400Regular.ttf')
    if not p.exists():p=Path('/usr/share/fonts/truetype/dejavu')/('DejaVuSans-Bold.ttf' if b else 'DejaVuSans.ttf')
    return ImageFont.truetype(str(p),n)
def label(d,at,s,n=30,c=white,b=0,a='lm'):
    f=font(n,b)
    box=d.textbbox(at,s,font=f,anchor=a)
    assert 0<=box[0] and box[2]<W,(s,box)
    d.text(at,s,font=f,fill=c,anchor=a)
def plate():
    x,y=np.meshgrid(np.arange(W)/W,np.arange(H)/H)
    g=np.exp(-4*((x-.85)**2+(y+.07)**2)*2)
    v=np.exp(-4*((x-.05)**2+(y-.3)**2))
    color=np.array(dark)+np.array([4,38,35])*g[...,None]+np.array([14,10,32])*v[...,None]
    return Image.fromarray(color.astype('uint8'))
def compile_renderer(temp):
    (temp/'edition').symlink_to(root.parents[1],target_is_directory=True)
    run=temp/'run';run.mkdir()
    s=(root.parent/'Glow48'/'render.cpp').read_text().split('struct Scene')[0]
    s=s.replace('W=1080,H=1920','W=288,H=288')
    (run/'paint.cpp').write_text(s+"""
static unique_ptr<Tile> tile;
extern "C" void setup(int style){tile.reset(new Tile(Rect{12,12,264,264,72,3.f,.14f},style,4));}
extern "C" void paint(unsigned char *dst,double time) {
    Frame frame(N,0);tile->draw(frame,time);memcpy(dst,frame.data(),N);
}
""")
    sp.run(['g++','-std=c++17','-O3','-fPIC','-shared','paint.cpp','-o','paint.so'],cwd=run,check=True)
    dll=ct.CDLL(str(run/'paint.so'))
    dll.paint.argtypes=[ct.c_void_p,ct.c_double];dll.paint.restype=dll.setup.restype=None
    return dll
def icon(test):
    res=3
    yy,xx=np.mgrid[:264*res,:264*res]/(264*res)
    a=np.array([68,92,129])+(1-yy*.7-xx*.3)[...,None]*np.array([26,34,45])
    o=Image.fromarray(a.astype('uint8'))
    d=ImageDraw.Draw(o)
    if test==0:
        # Original flashlight icon.
        d.rounded_rectangle((109*res,107*res,155*res,201*res),15*res,fill=white)
        d.polygon([(x*res,y*res) for x,y in [(93,91),(171,91),(152,124),(112,124)]],fill=white)
        d.rounded_rectangle((90*res,71*res,174*res,85*res),4*res,fill=white)
        d.rounded_rectangle((123*res,126*res,141*res,161*res),9*res,fill='#314B6A')
        d.ellipse((126*res,129*res,138*res,141*res),fill=white)
    else:
        d.rectangle((0,100*res,res*264,res*264),fill='#EAF4FF')
        ink='#31445B'
        x,y=132*res,180*res
        if test==1:
            d.ellipse((x-19*res,y-19*res,x+19*res,y+19*res),fill=ink)
            for i in range(8):
                def dot(r):return x+res*r*cos(i*pi/4),y+res*r*sin(i*pi/4)
                d.line((dot(27),dot(39)),fill=ink,width=6*res)
        else:
            d.polygon([((a+132)*res,(b+180)*res) for a,b in [(-37,-12),(-24,-12),(-3,-31),(-3,31),(-24,12),(-37,12)]],fill=ink)
            for r in (23,37):d.arc((x-r*res,y-r*res,x+r*res,y+r*res),310,50,fill=ink,width=6*res)
    m=Image.new('L',o.size,0)
    ImageDraw.Draw(m).rounded_rectangle((0,0,264*res-1,264*res-1),72*res,fill=255)
    o.putalpha(m)
    return o.resize((264,264),Image.Resampling.LANCZOS)
topics=[
('Nhấn và thả đèn pin','Độ rộng của viền so với lúc nghỉ','Vòng sáng co theo nút khi nhấn,','rồi trở lại cùng lúc khi thả tay.','Viền giữ nguyên','Viền đi theo nút'),
('Ẩn ô độ sáng','Độ sáng tương đối của viền','Khi ô 1×1 mờ dần rồi ẩn hẳn,','viền cũng tắt theo ô.','Còn viền sáng','Tắt cùng ô'),
('Vuốt thoát thật nhanh','Độ sáng tương đối của viền','Khi tín hiệu cũ đến sau cú vuốt,','viền vẫn tắt cho đến khi mở lại.','Sáng lại','Vẫn tắt')]
def back(test,base):
    im=base.copy();d=ImageDraw.Draw(im)
    line,a,b,c,l,r=topics[test]
    label(d,(48,70),'CONTROLLCENTER PLUS',25,mint,1)
    label(d,(852,70),'1.2.6-56',25,ash,1,'rm')
    label(d,(46,160),'Vòng sáng 1×1',72,white,1)
    label(d,(48,238),'Mô phỏng chậm từ dữ liệu kiểm thử',32,ash)
    for k in range(3):
        x=48+271*k
        d.rounded_rectangle((x,305,x+258,312),4,fill='#36455D' if k>=test else mint)
    label(d,(48,392),'0'+str(test+1),33,mint,1)
    label(d,(114,390),line,46,white,1)
    for k,x in enumerate(xs):
        col=(amber,mint)[k]
        d.rounded_rectangle((x-191,468,x+191,1004),46,fill='#172238',outline='#33435D',width=2)
        label(d,(x,531),('Bản 55','Bản 56')[k],34,col,1,'mm')
        label(d,(x,944),(l,r)[k],29,white,1,'mm')
    label(d,(450,1066),a,28,ash,0,'mm')
    label(d,(450,1164),b,35,white,1,'mm')
    label(d,(450,1216),c,35,white,1,'mm')
    d.line((48,1300,852,1300),fill='#34445B',width=2)
    label(d,(450,1355),'Hình minh họa, chưa quay trên iPhone',26,ash,0,'mm')
    return im
def render(target,stills):
    base=plate()
    a,b=(np.loadtxt(root/f'trace{n}.csv',delimiter=',') for n in (55,56))
    assert np.array_equal(a[:,:4],b[:,:4]) and a.shape==(900,6)
    assert (b[:300,2]==b[:300,4]).all() and (b[410:490,5]==0).all() and (b[727:,5]==0).all()
    assert (a[410:490,5]==1).all() and (a[727:856,5]==1).all()
    pixels=np.zeros((288,288,3),np.uint8)
    with tempfile.TemporaryDirectory() as td:
        lib=compile_renderer(Path(td))
        if not stills:
            proc=sp.Popen(['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r','60','-i','-','-an','-vcodec','libx264','-threads','5','-crf','16','-preset','veryfast','-pix_fmt','yuv420p','-movflags','+faststart',target],stdin=sp.PIPE)
        for test in range(3):
            sheet=back(test,base);body=icon(test)
            lib.setup(2 if test==1 else 1)
            for i in ([66,144,185] if stills else range(300)):
                f=300*test+i
                im=sheet.copy();d=ImageDraw.Draw(im)
                x=48+271*test
                d.rounded_rectangle((x,305,x+max(7,round(258*(i+1)/300)),312),4,fill=mint)
                lib.paint(pixels.ctypes.data,f/60)
                rim=Image.fromarray(pixels).crop((12,12,276,276))
                for k,x in enumerate(xs):
                    seq,j,sc,opacity,rs,ro=(a,b)[k][f]
                    assert test==seq and j==i
                    def sized(o,z):
                        n=2*round(150*z)
                        return o.resize((n,n),Image.Resampling.LANCZOS),150-n//2
                    tile=Image.new('RGB',(300,300),'#172238')
                    if opacity>0:
                        el,p=sized(body,sc)
                        m=el.getchannel('A').point(lambda z:z*opacity)
                        tile.paste(el,(p,p),m)
                    if ro>0:
                        el,p=sized(rim,rs)
                        layer=Image.new('RGB',tile.size,0);layer.paste(el,(p,p))
                        tile=ImageChops.add(tile,layer if ro>=1 else layer.point(lambda z:z*ro))
                    im.paste(tile,(x-150,576))
                    proportion=rs if not test else ro
                    d.rounded_rectangle((x-147,891,x+55,901),5,fill='#354763')
                    color=(amber,mint)[k]
                    if proportion>0:d.rounded_rectangle((x-147,891,x-147+max(6,round(202*proportion)),901),5,fill=color)
                    label(d,(x+149,896),f'{proportion:.0%}',25,color,1,'rm')
                if stills:im.save(f'{target}-{test}-{i}.jpg',quality=96)
                else:proc.stdin.write(im.tobytes())
        if not stills:
            proc.stdin.close()
            if proc.wait():raise SystemExit('encoding failed')
if __name__=='__main__':render(sys.argv[1],len(sys.argv)>2)
