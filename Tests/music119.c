#include "../Common/MusicBars.h"
#include "../Audio/CCPMDemandRetry119.h"
#include <assert.h>
#include <stdio.h>

typedef struct {
    unsigned paths,points;
    double energy,signature;
} Trace119;
static void point119(Trace119 *t,double x,double y,double w,MBColor c,double a) {
    assert(isfinite(x+y+w+a+c.r+c.g+c.b));
    assert(w>0 && a>=0 && a<=1);
    t->points++;
    t->energy+=(x*x+y*y)*a;
    t->signature+=((int)(t->points%37)-18)*(x+y*.7+w*4+37*c.r+11*c.g+3*c.b+a*23);
}
static void line119(void *ctx,double x,double y,double u,double v,double w,MBColor c,double a) {
    point119(ctx,x,y,w,c,a);
    point119(ctx,u,v,w,c,a);
}
static void spark119(void *ctx,double x,double y,double r,MBColor c,double a,double spin,unsigned shape) {
    Trace119 *t=ctx;
    point119(t,x,y,r,c,a);
    t->signature+=spin+shape;
}
static void rail119(void *ctx,const MBRailPoint *p,double w,MBColor c,double a) {
    Trace119 *t=ctx;
    t->paths++;
    for(int i=0;i<=MBRailSegments;i++) point119(t,p[i].x,p[i].y,w,c,a);
}
static Trace119 replay119(unsigned mode) {
    Trace119 t={0};
    MBPaint paint={&t,line119,spark119};
    for(int hz=60;hz<=120;hz+=60)for(int light=0;light<=1;light++){
        MBScene s;
        MBReset(&s,mode,24);
        s.light=light!=0;
        s.reverse100=light!=0;
        s.mystic.gain=1.25;
        for(int n=0;n<96;n++){
            MBInput input={.rms=.21};
            for(int j=0;j<MBBands;j++) input.v[j]=(float)(((n*37+j*71)%147)-18)/100;
            MBUpdate(&s,&input,1./hz,.7);
            s.phase=(s.reverse100?-1.:1.)*s.time*.35;
            s.mystic.cycle=MBTau*n/96.;
            if(MBUsesOrbit(mode)) MBDrawWithRails(&s,paint,true,rail119);
            MBDrawWithRails(&s,paint,false,rail119);
        }
    }
    return t;
}
// Reference moments recorded from the 118 renderer. Count all vertices,
// colored strokes and particles in order, including mirrored and rear faces.
// Tolerate subpixel floating-point variation between libm implementations.
static const Trace119 reference119[MBModeCount]={
        {0},
        {0,60446,3916086948.3160348,1380589.1712980582},
        {1536,464424,21351913202.480396,42815.062572395524},
        {5760,387240,47285021574.323837,2991944.7276296359},
        {21504,1138728,50774832758.263603,1545863.0988896026},
        {6912,651048,35599514046.56916,-522670.53697983909},
        {8064,617832,25955449106.245193,-3632420.6094363662},
        {10368,560808,25965474867.164749,300434.86209214083},
        {18432,963624,57352316651.480331,-1413436.313528996},
        {1536,313896,15483494336.021431,-154067.57451862676},
        {15816,1197040,53821945831.967232,4389852.6020674771},
};
static void retry119(void){
    CCPMDemandRetry119 retry={0};
    const uint64_t due[]={0,1000,3000,7000,15000,31000,63000,95000};
    for(unsigned i=0;i<sizeof(due)/sizeof(*due);i++){
        assert(retry.next==due[i]);
        assert(!CCPMDemandAttempt119(&retry,due[i],true));
        assert(retry.next==due[i]);
        if(i)assert(!CCPMDemandAttempt119(&retry,due[i]-1,false));
        assert(CCPMDemandAttempt119(&retry,due[i],false));
        assert(!CCPMDemandAttempt119(&retry,due[i],false));
    }
    assert(retry.failures==5);
}
int main(void){
    retry119();
    unsigned points=0,paths=0;
    for(unsigned i=1;i<MBModeCount;i++){
        Trace119 t=replay119(i),r=reference119[i];
        assert(t.paths==r.paths && t.points==r.points);
        assert(fabs(t.energy-r.energy)<.1);
        assert(fabs(t.signature-r.signature)<.001);
        points+=t.points;
        paths+=t.paths;
    }
    printf("PASS 119: 10 music styles, 60/120 Hz, full and paced, %u points, %u paths match 118. Idle notify recovery backoff OK.\n",points,paths);
    return 0;
}
