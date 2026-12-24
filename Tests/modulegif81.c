#include "../Common/ModuleGIFPolicy.h"
#include "../Common/SplitGeometry.h"
#include "../Common/SquareSlider.h"
#include <stdio.h>
#include <assert.h>
int main(void) {
    unsigned long long checks=0,unmasked=0;
    assert(CCGIFGroup(-1)<0 && CCGIFGroup(64)<0 && CCGIFQR==9 && CCGIFGroup(CCGIFQR)==9);
    for (int i=0;i<64;i++) assert(CCGIFGroup(i)==i);
    for (int n=0;n<=2001;n++) {
        CCPMArtHeader h=CCPMPlanArt(n);
        size_t len=CCPMArtLength(h);
        assert(CCGIFValid(h,len)==(n>=2 && n<=2000));
        assert(!CCGIFValid(h,len+1) && !CCGIFValid(h,len-1));
        if (n>=2 && n<=2000) {
            uint32_t delay[120]={0};double keys[120],seconds;
            unsigned sum=0;
            for (unsigned j=0;j<h.count;j++) {
                for(size_t k=CCPMFirstFrame(j,n,h.count);k<CCPMFirstFrame(j+1,n,h.count);k++){
                    unsigned ms=20+(k*73)%150;
                    delay[j]+=ms;sum+=ms;
                }
            }
            assert(CCPMArtTimes(delay,h.count,keys,&seconds));
            assert(fabs(1000*seconds-sum)<.00001);
            for (unsigned k=1;k<h.count;k++) assert(keys[k]>keys[k-1] && keys[k]<1);
        }
    }
    assert(!CCGIFValid((CCPMArtHeader){CCPMArtMagic,UINT32_MAX,UINT32_MAX},24));
    for (int layout=0;layout<7;layout++) for (int e=40;e<=106;e+=3) {
        double w=layout==1 || layout==3?e*2.16:e,h=layout==2?e*2.16:e;
        CCRect a={w/2-e*.24,h/2-e*.24,e*.48,e*.48};
        if (layout<2) a=CCPIconBox(w,h,layout,3);
        if (layout==2 || layout==3) a=CCSliderContents(w,h,layout==3,1,1,13,0).glyph;
        if (layout==4) a=CCPSquareContents(w,h,1,1,13,0).glyph;
        for (int zoom=25;zoom<=400;zoom+=15) for (int x=-64;x<=64;x+=4) for (int y=-64;y<=64;y+=4) {
            CCGIFBox f=CCGIFPlace(w,h,a.x+a.width/2,a.y+a.height/2,a.width,zoom,x,y);
            assert(f.side>0 && f.x<w && f.y<h && f.x+f.side>0 && f.y+f.side>0);
            if (!x && !y && zoom==100) assert(fabs(f.x-a.x)<.001 && fabs(f.y-a.y)<.001);
            double radius=layout==0?fmin(w,h)/2:19;
            if (!CCGIFNeedsClip(w,h,radius,f.x,f.y,f.side)) {
                unmasked++;
                // Independently check each inflated corner against the
                // closest point on the inner rectangle of the control.
                for (int cx=0;cx<2;cx++) for (int cy=0;cy<2;cy++) {
                    double x=f.x+(cx?f.side+1:-1), y=f.y+(cy?f.side+1:-1);
                    double px=fmax(radius,fmin(w-radius,x));
                    double py=fmax(radius,fmin(h-radius,y));
                    assert(hypot(px-x,py-y)<=radius+1e-9);
                }
            }
            checks++;
        }
    }
    assert(unmasked>0 && unmasked<checks);
    assert(CCGIFNeedsClip(50,50,25,0,0,50));
    assert(CCGIFNeedsClip(40,40,18,1,1,14));
    assert(!CCGIFNeedsClip(54,54,27,10.26,10.26,33.48));
    assert(!CCGIFNeedsClip(76,164,19,22,107,32));
    assert(CCGIFNeedsClip(76,164,19,22,107,128));
    assert(CCGIFNeedsClip(76,164,19,NAN,107,32));
    printf("PASS %llu safe clipping bypasses of %llu placements including 25-400%% extreme offsets.\n",unmasked,checks);
    CCGIFBox q=CCGIFPlace(75,75,37.5,37.5,32,NAN,INFINITY,-INFINITY);
    assert(q.side==32 && q.x==21.5 && q.y==q.x);
    printf("PASS %llu anchor, scale, offset and clipping cases; 2002 frame-count boundaries.\n",checks);
}
