"""Render comparison from simulated target opacities and illustrative artwork.
python3 Preview/Pull58/render.py destination.mp4 [--stills]
Requires Inter or DejaVu Sans, g++, ffmpeg, Pillow and NumPy.
"""
from pathlib import Path
import ctypes as ct,os,sys,tempfile,subprocess as sp
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageChops,ImageFilter
from functools import lru_cache
from math import pi,sin,cos
root=Path(__file__).resolve().parent
W,H=900,1400
a,b=[np.loadtxt(root/('trace%d.csv'%n),delimiter=',') for n in (57,58)]
assert a.shape==b.shape==(720,5) and np.array_equal(a[:,:4],b[:,:4])
assert (b[b[:,3]==0,4]==0).all() and (b[(b[:,0]==0)&(b[:,3]>0),4]==1).all()
xs=[238,662]
white='#F1F7FF';sub='#ADC2D7';mint='#68EBC9';peach='#FFB586'
@lru_cache(None)
def font(size,bold):
    f=Path(os.getenv('INTER_DIR','/usr/share/fonts/truetype/artifacts/inter'))/('Inter_700Bold.ttf' if bold else 'Inter_400Regular.ttf')
    if not f.exists(): f=Path('/usr/share/fonts/truetype/dejavu')/('DejaVuSans-Bold.ttf' if bold else 'DejaVuSans.ttf')
    return ImageFont.truetype(str(f),size)
def label(d,x,y,t,n,c=white,bold=False,anchor='mm'):
    f=font(n,bold)
    r=d.textbbox((x,y),t,font=f,anchor=anchor)
    assert 0<=r[0] and r[2]<W,(r,t)
    d.text((x,y),t,font=f,anchor=anchor,fill=c)
def plates():
    y,x=np.mgrid[0:H,0:W];v=np.exp(-((x-800)**2+(y-10)**2)/200000)
    z=np.exp(-((x-120)**2+(y-630)**2)/300000)
    return Image.fromarray((np.array([9,17,30])+v[:,:,None]*[2,29,29]+z[:,:,None]*[13,11,26]).astype(np.uint8))
def paint(temp):
    (temp/'edition').symlink_to(root.parents[1]);w=temp/'run';w.mkdir()
    s=(root.parent/'Glow48/render.cpp').read_text().split('struct Scene')[0]
    s=s.replace('W=1080,H=1920','W=720,H=1264')
    (w/'paint.cpp').write_text(s+"""
extern "C" void paint(unsigned char *dst, double t) {
    static vector<Tile> tiles;
    if(tiles.empty()){
        const Rect models[]={
            {14,108,512,336,72,2,0.00},
            {14,466,334,156,72,2,0.25},
            {374,466,334,156,72,2,0.46},
            {14,644,334,156,72,2,0.59},
            {374,644,334,156,72,2,0.71},
            {14,822,334,156,72,2,0.82},
            {550,106,160,160,80,2,0.06},
            {550,284,160,160,80,2,0.13},
            {370,820,160,160,80,2,0.26},
            {550,820,160,160,80,2,0.44},
            {10,1000,160,160,80,2,0.56},
            {190,1000,160,160,80,2,0.78},
            {370,1000,160,160,80,2,0.92}};
        for(Rect shape: models)tiles.emplace_back(shape,0,3);
    }
    static Frame frame(N,0);
    fill(frame.begin(),frame.end(),0);
    for(const Tile& tile:tiles)tile.draw(frame,t);
    memcpy(dst,frame.data(),N);
}
""")
    sp.run(['g++','-O3','-std=c++17','-fPIC','-shared','paint.cpp','-o','paint.so'],cwd=w,check=True)
    so=ct.CDLL(str(w/'paint.so'));so.paint.argtypes=[ct.c_void_p,ct.c_double];so.paint.restype=None
    return so
# Two small controls at the top, then five below the large modules.
pos=[(315,93),(315,182),(225,450),(315,450),(45,540),(135,540),(225,540)]
def screens():
    y,x=np.mgrid[:632,:360];z=np.exp(-((x-330)**2+(y-510)**2)/95000)
    q=np.exp(-((x-40)**2+(y-20)**2)/85000)
    home=Image.fromarray((np.array([16,27,47])+q[:,:,None]*[68,49,95]+z[:,:,None]*[4,73,71]).astype(np.uint8))
    d=ImageDraw.Draw(home)
    colors=['#488DEF','#EE8198','#8C86FF','#FFBF6B','#50CEBF','#67BCFF','#6A91D3','#54C989']
    for i in range(24):
        cx,cy=i%4*86+51,i//4*95+62
        d.rounded_rectangle((cx-27,cy-27,cx+27,cy+27),13,fill=colors[(i+3*(i//4))%8])
        shape=(cx-12,cy-12,cx+12,cy+12)
        if i%3==0:d.ellipse(shape,outline=white,width=5)
        elif i%3==1:d.rounded_rectangle(shape,4,outline=white,width=4)
        else:d.polygon([(cx-8,cy-12),(cx+12,cy),(cx-8,cy+12)],fill=white)
        d.rounded_rectangle((cx-16,cy+35,cx+16,cy+38),2,fill='#9AAEC5')
    d.rounded_rectangle((105,601,255,606),3,fill=white)
    panel=home.filter(ImageFilter.GaussianBlur(28))
    d=ImageDraw.Draw(panel)
    d.rounded_rectangle((7,54,262,221),36,fill='#18263D')
    for i in range(6):
        x=i%3*80+55;y=i//3*76+100
        d.ellipse((x-29,y-29,x+29,y+29),fill=['#3B526B','#1FB77C','#3483F4','#3483F4','#3483F4','#3B526B'][i])
        d.arc((x-12,y-12,x+12,y+12),-58,230,fill=white,width=3)
        d.ellipse((x-3,y-3,x+3,y+3),fill=white)
    for i in range(5):
        x=7+180*(i%2);y=233+i//2*89
        d.rounded_rectangle((x,y,x+166,y+77),36,fill='#1C3550' if i in (0,2,3,4) else '#142941')
        ink='#B2C9E4' if i in (0,2,3,4) else '#B3CFDE'
        d.ellipse((x+17,y+22,x+50,y+55),outline=ink,width=4)
        for j in range(2): d.rounded_rectangle((x+65,y+30+j*14,x+132-j*22,y+34+j*14),2,fill=ink)
    for i,(x,y) in enumerate(pos):
        d.ellipse((x-39,y-39,x+39,y+39),fill='#10233B')
        if i==0:
            d.ellipse((x-9,y-9,x+9,y+9),fill=white)
            for k in range(8):
                a=k*pi/4;d.line([(x+r*cos(a),y+r*sin(a)) for r in [13,19]],fill=white,width=3)
        elif i==1:
            d.polygon([(x+1,y-14),(x-9,y-6),(x-16,y-6),(x-16,y+6),(x-9,y+6),(x+1,y+14)],fill=white)
            for r in (12,18):d.arc((x-r,y-r,x+r,y+r),318,42,fill=white,width=3)
        elif i==2:
            d.polygon([(x-12,y-15),(x+12,y-15),(x+6,y-4),(x+6,y+16),(x-6,y+16),(x-6,y-4)],fill=white)
        elif i==3:
            for j in (-1,1):
                for k in (-1,1):
                    a=x+j*9;b=y+k*9;d.rectangle((a-6,b-6,a+6,b+6),outline=white,width=3)
        elif i==4:
            d.arc((x-16,y-16,x+16,y+16),-62,242,fill=white,width=4);d.line((x,y-20,x,y),fill=white,width=4)
        elif i==5:
            d.rounded_rectangle((x-19,y-12,x+19,y+14),6,fill=white);d.ellipse((x-9,y-8,x+9,y+10),fill='#24405C')
        else:
            d.ellipse((x-15,y-15,x+15,y+15),fill=white);d.ellipse((x-6,y-20,x+20,y+6),fill='#10233B')
    d.rounded_rectangle((105,601,255,606),3,fill=white)
    return home,panel
topics=[
    ('Vuốt mở','Viền sáng đi cùng các nút','ngay khi bạn kéo xuống.'),
    ('Giữ tay và kéo ngược','Viền vẫn sáng khi giữ tay','và tắt khi hủy thao tác.'),
    ('Đóng khi đang quay','Bản 58 giữ cách tắt viền của bản 57','để viền không còn trên màn hình chính.')]
def render(out,stills):
    bg=plates();home,cc=screens();pixel=np.zeros((1264,720,3),np.uint8)
    background=home.filter(ImageFilter.GaussianBlur(26))
    background.paste(home.crop((0,592,360,632)),(0,592))
    mask=Image.new('L',home.size);ImageDraw.Draw(mask).rounded_rectangle((0,0,359,631),40,fill=255)
    with tempfile.TemporaryDirectory() as temp:
        dll=paint(Path(temp))
        if not stills:
            proc=sp.Popen(['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r','60','-i','-','-an','-vcodec','libx264','-threads','4','-crf','16','-preset','veryfast','-pix_fmt','yuv420p','-movflags','+faststart',out],stdin=sp.PIPE)
        for test,(title,l1,l2) in enumerate(topics):
            board=bg.copy();d=ImageDraw.Draw(board)
            label(d,46,57,'CONTROLLCENTER PLUS',23,mint,True,'lm')
            label(d,852,57,'MÔ PHỎNG',23,sub,True,'rm')
            label(d,45,150,title,54,white,True,'lm')
            for j in range(3):
                x=46+273*j;d.rounded_rectangle((x,226,x+258,233),4,fill=mint if j<test else '#30425A')
            for x,v,c in zip(xs,['57','58'],[peach,mint]):
                label(d,x,303,'Bản 1.2.6-'+v,32,c,True)
                d.rounded_rectangle((x-185,358,x+185,1000),46,fill='#2C4256',outline='#537289',width=2)
            label(d,450,1067,'ĐỘ SÁNG VIỀN',21,sub,True)
            label(d,450,1165,l1,36,white,True);label(d,450,1215,l2,36,white,True)
            d.line((46,1280,854,1280),fill='#344A64',width=2)
            label(d,450,1336,'Mô phỏng bằng dữ liệu thử, chưa quay trên iPhone',25,sub)
            for j in ([0,35,77,130,157,236] if stills else range(240)):
                f=test*240+j;im=board.copy();d=ImageDraw.Draw(im)
                x=46+273*test;d.rounded_rectangle((x,226,x+max(7,round(258*(j+1)/240)),233),4,fill=mint)
                q=min(1.,float(a[f,3])*3.2)
                wall=Image.blend(home,background,q*q*(3.-2.*q))
                base=Image.blend(wall,cc,float(a[f,3]))
                dll.paint(pixel.ctypes.data,float(f)/100)
                lighting=Image.fromarray(pixel).resize(home.size,Image.Resampling.LANCZOS)
                for x,t,c in zip(xs,[a,b],[peach,mint]):
                    gain=float(t[f,4]*t[f,3]);rendered=ImageChops.add(base,lighting.point([round(i*gain) for i in range(256)]*3))
                    # The same native-host envelope drives both the interface
                    # and its decoration during this illustrative transition.
                    dy=round(-28*(1.-float(a[f,3])))
                    if dy and a[f,3]>0:
                        fg=ImageChops.add(cc,lighting.point([round(i*t[f,4]) for i in range(256)]*3))
                        shifted=cc.copy();shifted.paste(fg,(0,dy))
                        shifted.paste(home.crop((0,590,360,632)),(0,590))
                        rendered=Image.blend(wall,shifted,float(a[f,3]))
                    im.paste(rendered,(x-180,363),mask)
                    label(d,x,1067,f'{round(100*gain)}%',31,c,True)
                if stills:im.save(str(out)+f'-{f}.png')
                else:proc.stdin.write(im.tobytes())
        if not stills:proc.stdin.close();assert proc.wait()==0
if __name__=='__main__':render(sys.argv[1],'--stills' in sys.argv)
