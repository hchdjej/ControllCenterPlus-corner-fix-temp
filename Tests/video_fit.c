#include "../Common/VideoGeometry.h"
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
int main(int argc,char **argv) {
    uint64_t n=argc>1?strtoull(argv[1],NULL,10):1000000;
    assert(CCVDeadline(8,4,4)==5 && CCVDeadline(NAN,4,3)==4);
    assert(CCVCanRestore(.72,.72) && !CCVCanRestore(.1,.72) && !CCVCanRestore(NAN,.72));
    for(int fps=1;fps<=30;fps++){
        double d=1./fps;
        assert(CCVFrameHold(d,0)==d && CCVFrameHold(NAN,fps)==d);
        assert(fabs(CCVDeadline(4+d,4,4)-(4+d))<1e-8);
    }
    assert(CCVFrameHold(-1,NAN)==1./30.);
    uint32_t s=0x740a611;
    uint64_t sum=0;
    const int pairs[][2]={{1,1},{2,1},{2,3},{4,1},{1,3},{3,1},{1,2}};
    const unsigned masks[]={15,3,0,12};
    assert(!CCVValidBounds(NAN,2) && !CCVValidBounds(0,10) && !CCVValidBounds(32,INFINITY));
    assert(CCVClipShape(46,70,NAN,15,15).radius==0);
    assert(!CCVMatches(300,420,148,70) && !CCVMatches(148,70,70,148));
    assert(CCVProgress(NAN)==0 && CCVProgress(1.2)==1 && CCVProgress(-.1)==0);
    for(int expanded=-1;expanded<=15;expanded++) {
        unsigned seen=0;
        for(int rank=0;rank<15;rank++) {
            int slot=CCVSlotAt(rank,expanded,15);
            assert(slot>=0 && slot<15 && !(seen&(1u<<slot)));
            if (!rank) assert(slot==0);
            if(rank==1 && expanded>0 && expanded<15) assert(slot==expanded);
            seen|=1u<<slot;
        }
        assert(seen==32767);
    }
    for(uint64_t i=0;i<n;i++) {
        s=s*1664525u+1013904223u;
        int unit=44+(s&63),gap=6+((s>>12)&15),pair=i%7;
        int x=pairs[pair][0],y=pairs[pair][1];
        int w=x*unit+(x-1)*gap,h=y*unit+(y-1)*gap;
        if(s&64){int t=w;w=h;h=t;}
        if(s&128){w+=unit;h+=2*unit;}
        int r=(int)((s>>16)&255)-2;
        unsigned mask=masks[(s>>8)&3],outer=masks[(s>>10)&3];
        CCVShape shape=CCVClipShape(w,h,r,mask,outer);
        int diameter=r<0?0:2*r;
        if (diameter>w) diameter=w;
        if (diameter>h) diameter=h;
        if (shape.radius*2!=diameter || shape.corners!=(mask&outer)) abort();
        int dw=(int)((s>>24)&15)-8,dh=(int)((s>>28)&15)-8;
        if (CCVMatches(w,h,w+dw,h+dh)!=(abs(dw)<2 && abs(dh)<2)) abort();
        double delay=(double)dw*.125;
        double time=CCVDeadline(5+delay,5,4.99);
        if (time<5.006 || time>6. || (delay>=.125 && delay<=1. && time!=5+delay)) abort();
        double a=CCVProgress(dh/4.);
        if (a<0 || a>1 || (dh<=0 && a!=0) || (dh>=4 && a!=1)) abort();
        sum+=shape.corners+diameter+(unsigned)(time*1000)+(unsigned)(a*4);
    }
    printf("PASS video fit cases=%llu 7 shapes, rotation, expansion, masks, timing, alpha checksum=%llu\n",
           (unsigned long long)n,(unsigned long long)sum);
}
