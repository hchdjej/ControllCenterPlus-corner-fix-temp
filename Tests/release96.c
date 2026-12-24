#include "../Common/CornerGIF.h"
#include <assert.h>
#include <stdio.h>
int main(void) {
    for(int w=320;w<=1440;w+=4) for(int side=1;side<=300;side++) {
        CCPMCornerRect r=CCPMScreen95(w,640,side,150,0);
        r=CCPMAnchor96(r,w,640,w-16,82);
        assert(r.x==w-16-side && r.y==82 && r.side==side);
        r=CCPMAnchor96(r,w,640,w+10,-100);
        assert(r.x==w-side && r.y==0);
    }
    double keys[]={0,.2,.5,.6};
    for(unsigned fps=8;fps<=12;fps+=4) {
        for(unsigned i=0;i<120000;i++) {
            double t=(i+.125)/fps;
            double p=fmod(t,1.);
            unsigned expected=p<.2?0:p<.5?1:p<.6?2:3;
            assert(CCPMCaptureFrame96(keys,4,1.,fps,t)==expected);
            assert(CCPMCaptureFrame96(keys,2,.08,fps,t)==(i%2));
        }
    }
    assert(CCPMCaptureFrame96(keys,4,1,0,3)==0);
    assert(CCPMCaptureFrame96(keys,4,1,12,NAN)==0);
    puts("PASS 84300 layouts, 480000 recording frame samples (8/12 Hz, variable and short delays)");
}
