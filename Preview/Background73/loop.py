"""Generate the optional Album test clip. Run python3 loop.py lake.mp4."""
import math, subprocess, sys
import render as art
from PIL import Image, ImageDraw
art.S=3
art.sky.cache_clear()
from math import sin,cos,tau
def make_shore():
    import numpy as np
    color=np.array(art.sky(0))
    return Image.fromarray((np.all(color==[10,22,49],axis=2)*255).astype('uint8'))
shore=make_shore()
def frame(n):
    p=tau*(n%360)/360
    forest=art.sky(0)
    im=forest.copy()
    d=ImageDraw.Draw(im,'RGBA')
    # Each component completes a whole number of cycles over 360 frames.
    for i in range(96):
        y=166+i*.85;x=335+sin(i*515.8+p*4)*(.21*i+7)
        r=(.3+.7*sin(i*34+p*3)**2)*(19+i*.22)
        art.line(d,[x-r,y,x+r,y],(255,235,176,int((1-i/96)*130+15)),.75)
    # Clip the moving sun reflection to the lake and keep the shoreline still.
    im.paste(forest,(0,0),shore)
    for j in range(8):
        x=150+j*16+42*sin(p+j*.06);y=84-5*j+11*sin(j*14+p)
        f=2.8*cos(p*8+j)
        art.line(d,[x-4,y-f,x,y,x+4,y-f],(18,27,56,225),1)
    for j in range(38):
        x=(27*j)%500+12*sin(p+3*j);y=163+88*sin(p+9.7*j)
        art.dot(d,x,y,1+sin(4*p+j)*.45,(252,236,188,int(125+108*sin(4*p+j))))
    w,h=im.size;cx=w/2+16*sin(p);cy=h/2+6*cos(p)
    return im.transform((1280,720),Image.Transform.EXTENT,(cx-720,cy-405,cx+720,cy+405),Image.Resampling.BICUBIC)
if __name__=='__main__':
    assert frame(360).tobytes()==frame(0).tobytes()
    proc=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1280x720','-framerate','30','-i','-','-an','-c:v','libx264','-threads','3','-g','60','-crf','18','-preset','fast','-pix_fmt','yuv420p','-movflags','+faststart',sys.argv[1]],stdin=subprocess.PIPE)
    for n in range(360):proc.stdin.write(frame(n).tobytes())
    proc.stdin.close();sys.exit(proc.wait())
