"""Optional geometry fixture. Pass an unpacked LuuQuang theme directory.
No assets are imported or modified. This checks CAML bounds, not rendering.
"""
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET

def inspect(theme):
    document=ET.parse(theme/'Bundle/Shazam.ca/main.caml')
    root=document.getroot().find('{*}CALayer')
    def box(layer):
        _,_,width,height=map(float,layer.get('bounds').split())
        x,y=map(float,layer.get('position').split())
        return x-width/2,y-height/2,x+width/2,y+height/2
    x,y,xx,yy=box(root)
    shiftX=x-(xx-x)/2
    shiftY=y-(yy-y)/2
    children=list(root.find('{*}sublayers'))
    bounds=[box(c) for c in children]
    texts=[c for c in children if c.tag.endswith('TextLayer')]
    assert len(texts)>=2
    left=shiftX+min(b[0] for b in bounds)
    right=shiftX+max(b[2] for b in bounds)
    top=shiftY+min(b[1] for b in bounds)
    bottom=shiftY+max(b[3] for b in bounds)
    assert left<-(xx-x)/2 and right>(xx-x)/2
    # Compile the production fitting routine, then validate each layer and
    # both ends of each title within the same bounding area after fitting.
    with tempfile.TemporaryDirectory() as tmp:
        dst=Path(tmp)/'fit'
        c="""
#include "VideoLayout.h"
#include <stdio.h>
int main(void) {
    double x,y,w,h;
    if (scanf("%lf%lf%lf%lf",&x,&y,&w,&h)!=4) return 1;
    for (int a=24;a<=180;a+=2) for(int b=24;b<=80;b+=2) {
        CCVArtworkFit fit=CCVFitArtwork(x,y,w,h,-a*.5,-b*.5,a,b);
        printf("%d %d %.17g %.17g %.17g\\n",a,b,fit.scale,fit.dx,fit.dy);
    }
    for (int sw=185;sw<=585;sw+=3) for(int edge=24;edge<=85;edge+=2) {
        CCVHeaderRect r=CCVRecognitionSpace(sw,434,edge,47.);
        for (int q=1;q<=5;q++) {
            double ratio=q*.25;
            CCVArtworkFit f=CCVFitHeader(x,y,w,h,(r.x+2)/ratio,(r.y+2)/ratio,
                                         (r.w-4)/ratio,(r.h-4)/ratio);
            printf("sheet %d %d %.17g %.17g %.17g\\n",sw,edge,f.scale*ratio,f.dx*ratio,f.dy*ratio);
        }
    }
    return 0;
}
"""
        subprocess.run([os.environ.get('CC_FOR_BUILD','cc'),'-ICommon','-std=c11','-x','c','-','-lm','-o',dst],input=c,text=True,check=True)
        result=subprocess.check_output([dst],input=f"{left} {top} {right-left} {bottom-top}\n",text=True)
        sheets=0
        for line in result.splitlines():
            if line.startswith('sheet '):
                width,edge,scale,dx,dy=map(float,line.split()[1:])
                assert abs((left+right)*scale/2+dx-width/2)<1e-6
                for l,t,r,b in bounds:
                    assert width*.26<=(l+shiftX)*scale+dx<(r+shiftX)*scale+dx<=width*.74
                    assert 7.9999<=(t+shiftY)*scale+dy<(b+shiftY)*scale+dy<=edge-5.9999
                if width==356 and edge==62 and sheets%5==0:
                    print('PASS Luu Quang 356pt fixture, fitted %.2f x %.2f pt, label gap %.2f pt'%(
                        (right-left)*scale,(bottom-top)*scale,edge-bottom*scale-dy))
                    assert (right-left)*scale>130 and (bottom-top)*scale>40
                sheets+=1
                continue
            width,height,scale,dx,dy=map(float,line.split())
            for l,t,r,b in bounds:
                assert -width/2+1.999<=(l+shiftX)*scale+dx<(r+shiftX)*scale+dx<=width/2-1.999
                assert -height/2+1.999<=(t+shiftY)*scale+dy<(b+shiftY)*scale+dy<=height/2-1.999
        print('PASS Shazam CAML geometry,',len(bounds),'layers including',len(texts),'text layers,',
              len(result.splitlines())-sheets,'legacy bounds and',sheets,'expanded header transforms, no device rendering')
if __name__=='__main__': inspect(Path(sys.argv[1]))
