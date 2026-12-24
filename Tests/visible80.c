#include "../Common/CCPMVisibleBars80.h"
#include "../Common/CCPMHealth78.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>
static void packets(void){
    CCPMHealth78 h={0};
    for(unsigned i=0;i<=36000;i++) {
        uint64_t t=10000+i*1000/30;
        unsigned step=i%6;
        CCPMHealthPacket80(&h,t,2,step<4?1:0,10000+(i/6)*200);
        if(i && i%30==0)assert(h.hz==5);
    }
    CCPMHealthPacket80(&h,1210033,2,3,1210033);
    CCPMHealthPacket80(&h,1210066,2,1,1210000);
    assert(h.frames==1);
    CCPMHealthPacket80(&h,1211033,2,0,0);
    assert(h.hz==1 && h.gap==9);
    CCPMHealthPacket80(&h,1212033,2,0,0);
    assert(!h.hz && h.gap==19);
    CCPMHealthPacket80(&h,1212100,3,4,1212100);
    assert(!h.hz && !h.frames && !h.gap && h.source==4);
    CCPMHealthPacket80(&h,1212150,0,4,1212150);
    assert(!CCPMHealthWord78(&h));
    puts("PASS 36000 ticks at 30 Hz with 5 Hz samples reported 5 Hz. Source switch, silence and layout reset OK.");
}
int main(void) {
    packets();
    double x[96],previous[96]={0},cap[96];
    unsigned skipped=0,updates=0;
    for(unsigned j=0;j<200000;j++) {
        unsigned n=(j/1000)%2?51:24;
        double threshold=j%2?.125:(1./128);
        bool visible=false,changed=false;
        for(unsigned i=0;i<n;i++) {
            cap[i]=(i%7==0)?9.:0.;
            x[i]=(i%7==0)?(12.+(i+j)%19):4.;
        }
        if (j%4==0) x[(j*11)%n]=2.+(j%20)*.03;
        for(unsigned i=0;i<n;i++) {
            double limit=cap[i]>0?cap[i]:32.;
            visible|=fabs(fmin(limit,x[i])-fmin(limit,previous[i]))>=threshold;
            changed|=fabs(x[i]-previous[i])>=threshold;
        }
        bool redraw=CCPMVisibleBarsChanged80(x,previous,cap,n,threshold);
        assert(redraw==visible && (!redraw || changed));
        skipped+=changed && !redraw;
        if(redraw) { memcpy(previous,x,n*sizeof(*x));updates++; }
    }
    assert(updates && skipped);
    printf("PASS 200000 mixed clipping tests. %u visible path changes and %u invisible raw changes skipped.\n",updates,skipped);
    return 0;
}
