// One deterministic input per ID, with paired v55 and v56 decisions.
// This exercises shared C functions, never a simulated GPU, recorder or OS.
#include "../Common/GlowCell56.h"
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>

static uint64_t mix(uint64_t x) {
    x+=UINT64_C(0x9e3779b97f4a7c15);
    x=(x^(x>>30))*UINT64_C(0xbf58476d1ce4e5b9);
    x=(x^(x>>27))*UINT64_C(0x94d049bb133111eb);
    return x^(x>>31);
}
static uint64_t quant(double d) {return (uint64_t)(d*8192.+.5);}
static void curves(void) {
    size_t samples=0,waves=0;
    for(int n=96;n<=CCGMaxFrames;n+=4) for(int i=0;i<=n;i++) {
        double u=(double)i/n;
        CCGTideSample56 s=CCGTideAt56(u);
        assert(s.alpha==CCGTideFade(u) && s.foam==CCGFoam(u) && s.crest==CCGCrest(u));
        for(int j=0;j<4;j++) {
            double original=fmin(1.,fmax(0.,1.43*CCGDrift(u)-CCGTideTrail(j)));
            assert(s.tail[j]==original && original<=s.crest);
        }
        samples++;
    }
    for(int side=44;side<=148;side+=8)for(int sc=2;sc<=3;sc++)for(int r=0;r<=38;r+=19)
        for(int lv=1;lv<=5;lv++) {
            CCGTrack p=CCGFit(side,side,r,lv,sc);
            int count=p.samples<128?128:p.samples;
            for(int j=0;j<=count;j++) {
                double u=(double)j/count;
                CCGPoint q=CCGAt(p,u);
                for(int f=0;f<64;f++)for(int k=0;k<2;k++) {
                    double wave=CCGWave(u,(double)f/64,k);
                    CCGPoint a=CCGShiftFrom(p,q,wave);
                    CCGPoint old=CCGAt(p,u);
                    double d=fmax(.38-p.inset,fmin(wave,fmax(0.,p.r-fmax(.5,p.width*.40))));
                    assert(a.x==old.x-d*old.nx && a.y==old.y-d*old.ny);
                    waves++;
                }
            }
        }
    printf("PASS %zu tide samples x 7 values and %zu aurora vertices unchanged\n",samples,waves);
    assert(!CCGPressFit56(80,80,80,80,NAN,1,78,78));
    assert(!CCGPressFit56(80,80,80,80,20,20,0,0));
    assert(!CCGPressFit56(80,80,80,80,0,0,INFINITY,80));
    assert(!CCGPressFit56(80,80,80,80,2,10,76,60));
    assert(!CCGPressFit56(80,80,40,40,20,20,40,40));
}
int main(int argc,char **argv) {
    if(argc==1){curves();return 0;}
    assert(argc==3);
    uint64_t start=strtoull(argv[1],0,10),n=strtoull(argv[2],0,10),hash=0;
    uint64_t t[16]={0};
    for(uint64_t i=start;i<start+n;i++){
        uint64_t a=mix(i),b=mix(a);
        bool recorded=i&1,independent=a&1;
        int scale=2+((i>>1)&1),style=(a>>3)%7,level=1+(b>>1)%5;
        double base=44+((a>>8)%103),delta=((int)((b>>33)&3)-2.)/scale;
        double w=base+delta,h=base-delta,r=fmin(38.,fmin(w,h)/2.);
        assert(CCGSingleCell(w,h,base,base));
        double s=.61+.39*((b>>8)&1023)/1023.;
        // A negative control is displaced from centre, never a new host.
        double x=w*(1.-s)*.5+(independent?1.5:0),y=h*(1.-s)*.5;
        bool aligned=CCGAligned(w,h,x,y,w*s,h*s);
        bool keep=aligned||CCGPressFit56(w,h,w,h,x,y,w*s,h*s);
        assert(keep==!independent);
        t[recorded]++;t[2+independent]++;
        t[4]+=!independent && !aligned;t[5]+=!independent && !keep;
        t[6]+=independent && keep;
        double phase=(double)(a&0xffff)/65536.;
        CCGShapeID shape={w,h,w,h,0,r,scale,phase,level,style,true},next=shape;
        bool real=b&1;
        double eps=real?1./scale:((a>>24)&255)/(double)(scale*131072);
        next.width=next.clipWidth=w+eps;
        bool oldReuse=CCGSameShape(shape,next),reuse=CCGReusable56(shape,next);
        assert(reuse==!real);
        t[7]+=!real && !oldReuse;t[8]+=!real && !reuse;
        t[9]+=real && !reuse;
        next=shape;next.style=(style+1)%7;
        assert(!CCGReusable56(shape,next));
        double raw=(double)((b>>36)&1023)/1023.;
        bool lone=(b>>32)&1;
        CCGGate old=CCGEntry55(true,0),current=old;
        CCGUpdate55(&old,lone?1:raw);CCGUpdate56(&current,lone?1:raw);
        t[10]+=lone;t[11]+=lone && old.alpha>0;t[12]+=lone && current.alpha>0;
        if(lone)assert(current.alpha==0);
        if(!lone && raw<.999)assert(old.alpha==current.alpha);
        double side=fmax(w,h)*1.44,density=CCGWheelScale55(side,scale,recorded);
        assert(density*side<=(recorded?320.001:384.001));
        double edge=CCGEdge55(-(double)((a>>42)&255),700.+(b&511));
        CCGGate shown={CCGShown,CCGVisibility(raw),raw<.999};
        bool zoom=(a>>34)&1;
        double val=CCGSurface55(shown,zoom,edge);
        assert(val>=0 && val<=edge && val<=shown.alpha && (!zoom||!val));
        t[13]+=zoom;t[14]+=!zoom && edge==0;
        shown.stage=CCGClosing;
        assert(!CCGUpdate56(&shown,raw) && !CCGSurface55(shown,false,1));
        t[15]++;
        hash^=mix(i^(quant(raw)<<39)^(quant(density)<<18)^(quant(val)<<4)^
            ((uint64_t)keep<<8)^((uint64_t)reuse<<14)^((uint64_t)style<<60)^level^quant(current.alpha));
    }
    printf("%"PRIu64" %"PRIu64,start,n);
    for(unsigned j=0;j<16;j++)printf(" %"PRIu64,t[j]);
    printf(" %016"PRIx64"\n",hash);
}
