// Linux host regression test. Geometry/timing signals are synthetic inputs
// to the shipped code. This does not run SpringBoard or decode video.
#include "../Common/VideoMotion.h"
#include <assert.h>
#include <inttypes.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#ifdef NDEBUG
#error Run with assertions enabled
#endif
static bool near(double a,double b){return fabs(a-b)<1e-8;}
static void fixture(void) {
    // Approximate sheet edges from IMG_1238 at 3x, not the asset's
    // original coordinates. Leave the native title and spinner alone.
    double w=(1080.-12.)/3.,h=(1342.-40.)/3.,title=(227.-40.)/3.;
    CCVHeaderRect header=CCVRecognitionSpace(w,h,title,(191.-40.)/3.);
    double aw=112.46,ah=36.96;
    CCVArtworkFit fit=CCVFitHeader(-54.48,-18.48,aw,ah,header.x+2,header.y+2,header.w-4,header.h-4);
    assert(aw*fit.scale>130 && aw*fit.scale<=160.001);
    assert(near(fit.dx+(aw*.5-54.48)*fit.scale,w*.5));
    assert(fit.dy+ah*.5*fit.scale<=title-6.+1e-8);
    assert(fit.dy-ah*.5*fit.scale>=8.-1e-8);
    assert(CCVNeedsHeaderCopy(32,32,160,48));
    assert(CCVNeedsHeaderCopy(100,10,160,48));
    assert(CCVNeedsHeaderCopy(0,0,160,48));
    assert(!CCVNeedsHeaderCopy(150,42,160,48));
    assert(!CCVNeedsHeaderCopy(32,32,NAN,48));
    assert(!CCVRecognitionSpace(174,250,title,40.).w);
    assert(!CCVRecognitionSpace(356,116,title,40.).w);
    assert(!CCVRecognitionSpace(356,245,11.,50.).w);
    assert(!CCVRecognitionSpace(NAN,456,48,42).w);
    assert(CCVRecognitionSpace(356,420,INFINITY,50).w);
    assert(CCVFitHeader(1,1,INFINITY,2,3,4,36,36).scale==1);
    printf("PASS Shazam 3x fixture, fitted CAML bounds %.2f x %.2f pt, space to title %.2f pt (geometry only)\n",
        aw*fit.scale,ah*fit.scale,title-(fit.dy+ah*.5*fit.scale));

    // Samples chosen from three visible tails of the 30 fps input.
    // Assume that the shell stays at 1, while its inner content fades.
    // These are hypotheses, not measurements of native layer opacity.
    const double at[]={.667,3.306,6.609};
    for (unsigned i=0;i<3;i++) {
        CCVFadeHistory s={0};
        for (int frame=-9;frame<=12;frame++) {
            double inner=CCVProgress(-frame/9.);
            if (frame>5) inner=1.; // model resets before didDisappear
            double v=CCVGridSignal(1.,inner,inner*inner,false);
            double result=CCVPanelSignal(&s,CCVPresented,v,at[i]+frame/30.,false,false);
            if (frame>=0) assert(result==0.);
            else assert(result>0.);
        }
        assert(CCVPanelSignal(&s,CCVClosing,1.,at[i]+.43,false,false)==0);
        assert(CCVPanelSignal(&s,CCVHidden,1.,at[i]+.5,false,false)==0);
        assert(!s.seen && s.until==0);
        assert(CCVPanelSignal(&s,CCVOpening,1.,at[i]+.51,false,false)==1.);
    }
    assert(CCVGridSignal(1.,0.,1.,false)==1.);
    assert(CCVGridSignal(1.,0.,NAN,false)==1.);
    assert(CCVGridSignal(0.,NAN,NAN,false)==0.);
    assert(CCVGridSignal(0.,0.,0.,true)==1.);
    assert(CCVControlSignal(.9,.7,1.)==0.);
    assert(CCVControlSignal(.9,1.,0.)==0.);
    assert(!CCVShouldPark(false,true,0.,0.));
    assert(CCVShouldPark(true,true,1.,0.));
    assert(CCVShouldPark(true,false,1.,1.));
    assert(CCVFrameAnchor(NAN,6.,.04)==6.);
    assert(CCVFrameAnchor(4.,6.,.04)==6.);
    assert(CCVFrameAnchor(6.,6.005,.04)==6.);
    CCVFadeHistory s={0};
    assert(CCVPanelSignal(&s,CCVPresented,1,1,false,false)==1);
    assert(CCVPanelSignal(&s,CCVPresented,0,1.1,false,false)==0);
    assert(CCVPanelSignal(&s,CCVPresented,1,1.2,false,false)==0);
    assert(!CCVMayRecover(s,1.38,true,false,false,false,1));
    assert(CCVMayRecover(s,1.6,true,false,false,false,1));
    assert(!CCVMayRecover(s,1.6,true,true,false,false,1));
    assert(!CCVMayRecover(s,1.6,true,false,false,true,1));
    assert(!CCVMayRecover(s,1.6,true,false,true,false,1));
    assert(!CCVMayRecover(s,1.6,true,false,false,false,.8));
    assert(CCVPanelSignal(&s,CCVPresented,1,1.6,false,false)==1);
    assert(CCVPanelSignal(&s,CCVClosing,.2,2,false,false)==.2);
    assert(CCVPanelSignal(&s,CCVClosing,.7,2.04,false,false)==.2);
    assert(CCVPanelSignal(&s,CCVPresented,.2,2.05,false,true)==1);
    assert(!s.seen && !s.until);
    // Quantify only scheduler drift for deterministic, isolated 5 ms
    // late reads, with all other frames available 10 ms early.
    double old=1,newClock=1,prev=1,hold=1./30.;
    for(int f=1;f<=300;f++) {
        double d=(f%10==0?.005:-.010);
        old=CCVDeadline(old+hold,old+hold+d,old);
        double nominal=newClock+hold;
        prev=CCVDeadline(nominal,nominal+d,prev);
        newClock=CCVFrameAnchor(nominal,prev,hold);
    }
    assert(near(old,11.15) && near(newClock,11.));
    printf("PASS three simulated tails, reverse, clear, reopen; synthetic clock drift after 300 frames old=%.1f ms new=%.1f ms\n",
        (old-11.)*1000,fabs(newClock-11.)*1000);
}
enum { WORKERS=8 };
typedef struct {uint64_t start,end,normal,capture,headers,reversals,closes,paused,hash;} Part;
static uint64_t scramble(uint64_t x) {
    x=(x^(x>>30))*UINT64_C(0xbf58476d1ce4e5b9);
    x=(x^(x>>27))*UINT64_C(0x94d049bb133111eb);
    return x^(x>>31);
}
static void *exercise(void *pointer) {
    Part p=*(Part*)pointer;
    for(uint64_t k=p.start;k<p.end;k++) {
        uint64_t r=scramble((k>>1)+UINT64_C(0x28fe1971221238));
        bool capture=k&1;
        if (capture) p.capture++;else p.normal++;
        CCVEnvironment env={true,capture,!!((r&31)==1),!!((r&127)==2),!!((r&127)==3)};
        unsigned limit=CCVLimit(env);
        assert(limit==((env.hot || env.reduce)?0:4));
        double signal=((r>>7)&1023)/1023.;
        double scale=.70+((r>>17)&127)*.003;
        double actual=CCVControlSignal(signal,scale,1.);
        assert(actual>=0 && actual<=signal);
        assert(CCVGridSignal(1.,actual,1.,false)==1.);
        double pair=CCVGridSignal(1.,actual,actual*.79,false);
        CCVFadeHistory state={1.,0.,true};
        bool reverse=(r>>24)&1;
        double alpha=CCVPanelSignal(&state,CCVPresented,pair,1.,false,false);
        assert(alpha>=0 && alpha<=1.);
        if (reverse) {
            double value=CCVPanelSignal(&state,CCVPresented,1.,1.05,false,true);
            assert(value==1 && !state.seen && !state.until);p.reversals++;
        } else {
            double drop=CCVPanelSignal(&state,CCVClosing,signal,1.05,false,false);
            assert(drop<=alpha);
            assert(CCVExitDuration(drop)>=0 && CCVExitDuration(drop)<=.10);
            bool park=CCVShouldPark(true,true,signal,drop);
            assert(park==(signal*drop<.01));
            p.paused+=park;p.closes++;
        }
        double hold=1./(24.+((r>>25)&3)*2.);
        double late=((int)((r>>27)&127)-48)/1000.;
        double deadline=CCVDeadline(1.+hold,1.+hold+late,1.);
        double base=CCVFrameAnchor(1.+hold,deadline,hold);
        assert(base<=deadline && deadline-base<=.01600001);
        if (late>.017) assert(base==deadline);
        if (late<.010) assert(near(base,1.+hold));
        // Transform from sheet to stock package coordinates and back.
        double width=185+((r>>34)&511),height=145+((r>>43)&511);
        double title=22+((r>>52)&63),ratio=.25+((r>>58)&63)/32.;
        CCVHeaderRect box=CCVRecognitionSpace(width,height,title,48.);
        double aw=112.46,ah=36.96;
        CCVArtworkFit fit=CCVFitHeader(-54.48,-18.48,aw,ah,(box.x+2.)/ratio,(box.y+2.)/ratio,
                                      (box.w-4.)/ratio,(box.h-4.)/ratio);
        double x=(fit.dx-54.48*fit.scale)*ratio;
        double y=(fit.dy-18.48*fit.scale)*ratio;
        double right=x+aw*ratio*fit.scale,bottom=y+ah*ratio*fit.scale;
        assert(fit.scale>0 && near(x+right,width));
        assert(x>=width*.26 && right<=width*.74 && y>=7.99999 && bottom<=title-5.99999);
        assert(bottom<=height*.4 && bottom<=67.000001);
        double clipped=((r>>23)&255)/255.;
        bool hard=CCVNeedsHeaderCopy(box.w*clipped,box.h,box.w,box.h);
        assert(hard==(clipped<.70));
        p.headers++;
        p.hash^=scramble(r+limit+(uint64_t)(bottom*1e6)+(uint64_t)(alpha*1e8)+(uint64_t)(base*1e7)+capture*7);
    }
    *(Part*)pointer=p;
    return NULL;
}
int main(int argc,char **argv) {
    fixture();
    uint64_t n=argc>1?strtoull(argv[1],NULL,10):1000000;
    assert(n && n<=UINT64_MAX/WORKERS);
    Part parts[WORKERS]={0},s={0};pthread_t threads[WORKERS];
    for(int i=0;i<WORKERS;i++) {
        parts[i].start=n*i/WORKERS;parts[i].end=n*(i+1)/WORKERS;
        assert(!pthread_create(&threads[i],NULL,exercise,&parts[i]));
    }
    for(int i=0;i<WORKERS;i++){
        assert(!pthread_join(threads[i],NULL));
        Part v=parts[i];s.normal+=v.normal;s.capture+=v.capture;s.headers+=v.headers;
        s.reversals+=v.reversals;s.closes+=v.closes;s.paused+=v.paused;s.hash^=v.hash;
    }
    assert(s.normal==n-n/2 && s.capture==n/2 && s.headers==n && s.reversals+s.closes==n);
    printf("PASS motion cases=%"PRIu64" normal=%"PRIu64" capture=%"PRIu64" header=%"PRIu64
        " reverse=%"PRIu64" close=%"PRIu64" parked=%"PRIu64" hash=%016"PRIx64"\n",
        n,s.normal,s.capture,s.headers,s.reversals,s.closes,s.paused,s.hash);
}
