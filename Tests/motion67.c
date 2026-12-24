// Device-independent layout and time checks. This is not an iOS benchmark.
#include "../Common/CCPMSpectrum.h"
#include "../Common/CCPMMotion.h"
#include "../Common/MusicBars.h"
#include "../MusicPlus/AlbumMath.h"
#include <assert.h>
#include <stdio.h>

static const CCPMusicValues base={.8,0,0,0,0,13,0,0,1,0,44};
static void geometry(void) {
    unsigned cases=0, fitted=0, clipped=0;
    for (unsigned i=0;i<500000;i++) {
        double w=120+floor(MBUnit(i)*310),h=120+floor(MBUnit(i+33111)*160);
        double knob=(i%43)==42?0:5.+(i%41)*.5;
        CCPMusicValues v=base;
        if (i%3) {
            v.artX=180*MBUnit(i+23)-90;v.artY=180*MBUnit(i+51)-90;
            v.scale=.6+1.2*MBUnit(i+41);
            v.textX=240*MBUnit(i+245)-120;v.textY=240*MBUnit(i+88)-120;
            v.font=10+20*MBUnit(i+18);v.seekX=240*MBUnit(i+36)-120;
            v.length=.5+MBUnit(i+13);v.timeY=240*MBUnit(i+842)-120;
            v.buttonY=240*MBUnit(i+621)-120;
        }
        CCPMusicFrames original=CCPMusicFit(w,h,v), f=original;
        CCPMSpectrumSpace s=CCPMSpectrumFit(&f,w,h,false,true,knob);
        CCPMusicFrames saved=f;
        CCPMExclusion off=CCPMFitRing(&f,original,w,h,false,false,knob,&s);
        assert(!off.r && !memcmp(&f,&saved,sizeof(f)));
        CCPMExclusion ex=CCPMFitRing(&f,original,w,h,false,true,knob,&s);
        cases++;
        if (!ex.r) { assert(!memcmp(&f,&saved,sizeof(f)));continue; }
        fitted++;
        assert(f.side+1e-6>=saved.side && f.side<=original.side+1e-6);
        assert(f.coverY>=ex.r && f.coverX>=ex.r && f.coverX+ex.r<=f.labelX-2.99);
        assert(f.labelY+ceil(f.font*1.22)+1.5<=s.top-1.9999);
        assert(f.labelY-ceil(f.font*1.22)-1.5>=1.999);
        assert(fabs(f.seekY-ex.base-CCPMBarGap(knob))<1.e-6);
        unsigned n=CCPMSpectrumCount(f.length);
        for (unsigned j=0;j<n;j++) {
            double x=f.seekX-(n-1)*3.+6.*j;
            double cap=CCPMBarLimit(ex,x,s.height);
            assert(cap>=2 && cap<=32);
            double dx=fmax(0,fabs(x-ex.x)-1.5),dy=ex.base-ex.y-cap*s.height/32.;
            assert(dx>=ex.r+2-1e-5 || (dy>=-1e-5 && hypot(dx,dy)>=ex.r+2-1e-5));
            clipped+=cap<32;
        }
        double beat=.3+2.2*MBUnit(i+5765), zoom=1.+fmin(.22,.095*beat);
        double strength=.3+2.2*MBUnit(i+115),width=.05+9.95*MBUnit(i+71);
        double disc=CCPMDiscSide(f.side,ex.r/zoom,true,i&1,width,strength,false);
        double end=FMSpokeEnd(FMAlbumGeometry(i&1,width).start,1.,strength)+2.2;
        assert(disc*zoom*end/64.<=ex.r+1e-6);
        for (unsigned style=1; style<MBModeCount;style++) {
            double room=(ex.r-1)*2*MBRadius(style)/(disc*zoom);
            MBContour c=MBContourFit(style,room);
            for (int k=-8;k<=8;k++) {
                double x=k*MBRange(style)/8;
                assert(fabs(MBContourPoint(c,x))<=room+1.e-5);
                assert(fabs(MBContourPoint(c,x))<=1.08*fabs(x)+1.e-5);
            }
        }
    }
    printf("PASS %u layouts, %u fitted headers, %u guarded columns, 8 outer contours\n",cases,fitted,clipped);
    CCPMusicFrames o=CCPMusicFit(263,162,base),f=o;
    CCPMSpectrumSpace s=CCPMSpectrumFit(&f,263,162,false,true,12);
    double oldRoom=fmax(f.side*.5,fmin(f.coverY,s.top-f.coverY-1)-1);
    double old=CCPMDiscSide(f.side,oldRoom,true,false,3,1,false);
    CCPMExclusion ex=CCPMFitRing(&f,o,263,162,false,true,12,&s);
    double disc=CCPMDiscSide(f.side,ex.r,true,false,3,1,false);
    printf("3x2 263x162, 12 pt knob, 1x, disc %.2f -> %.2f pt. Outer core tips at full level %.2f -> %.2f pt. Bars %u, height %.2f.\n",
        old,disc,2*old*43.75/64,2*disc*43.75/64,CCPMSpectrumCount(f.length),s.height);
    assert(disc>50 && disc>=old*1.4 && f.seekY==o.seekY);
}

static void duration(void) {
    for(unsigned n=0;n<=50;n++) {
        assert(CCPMOuterSparks(n,true,false)==n);
        assert(CCPMOuterSparks(n,false,true)==0);
        unsigned outer=CCPMOuterSparks(n,true,true);
        assert(outer<=n && (!n || outer<n) && (n<=1 || outer));
    }
    CCPMRecovery r={0};
    uint64_t seen=50000;
    assert(!CCPMReopen(&r,51199,seen,true));
    uint64_t t=51200;
    for (int i=0;i<12;i++){
        assert(CCPMReopen(&r,t,seen,true));
        t+=(2000ULL<<(i>3?3:i));
        assert(!CCPMReopen(&r,t-1,seen,true));
    }
    assert(!CCPMReopen(&r,t,seen,false) && !r.waits);
    assert(!CCPMReopen(&r,t,t,true));
    double history[72]={0},out[72],levels[72],height=0,prev=0,birth=0;
    unsigned serial=0,frames=0,quiet=0,stops=0,retries=0,resumed=0;
    CCPMSparkArea box={49,39,46,42,9,154,24};
    FMRingParticle particles[50]={0};
    uint64_t lastFrame=0;
    for (unsigned second=0;second<7200;second++) {
        bool rec=(second/9)%2, low=second%157<7,hot=second%173<4;
        unsigned fps=CCPMFrameRate(rec,low,hot);
        for (unsigned k=0;k<fps;k++) {
            double dt=1./fps,now=100+second+k*dt;
            uint64_t ms=(uint64_t)(now*1000);
            bool active=second%100!=99,stall=second%40<2;
            if(!active) {
                assert(!CCPMReopen(&r,ms,lastFrame,false));++stops;
                memset(particles,0,sizeof(particles));birth=0;lastFrame=0;continue;
            }
            if (!lastFrame || !stall) lastFrame=ms;
            retries+=CCPMReopen(&r,ms,lastFrame,true);
            double signal=(stall || second%19==3)?0:.1+.88*MBUnit((unsigned)ms);
            enum CCPMSource src=CCPMSelectSource(active,ms,1,lastFrame,signal,0,0,0);
            if (signal>0) { assert(src==CCPMDirect);if (second%40==2 && !k) ++resumed; }
            for(int j=0;j<72;j++) levels[j]=signal*MBUnit(j+frames);
            double energy=0;
            for(unsigned b=0;b<CCPMFrameSteps(dt);b++) {
                energy=FMRingEnvelope(history,levels,out);
                height=FMBarHeight(height,signal,5,24);
            }
            assert(energy>=0 && energy<=1 && height>=2 && height<=32);
            double level=CCPMParticleLevel(energy,CCPMPeak(levels,72));
            unsigned count=CCPMSparkBudget(20,level,prev,now-birth,!birth);
            if (!signal) {assert(!count);++quiet;}
            prev=level;
            for(int j=0;j<20;j++) {
                FMRingParticle *p=&particles[j];
                if (p->life<=0 && count) {
                    ++serial;CCPMNewSpark(p,serial,energy,MBUnit(serial),MBUnit(serial+10),MBUnit(serial+20),serial);
                    p->radius=FMSpokeEnd(32.75,out[j],1.)+3.5;
                    --count;birth=now;
                }
                if (p->life<=0) continue;
                double a=CCPMStepSpark(p,dt,box,.8);
                assert(a>=0 && a<=1 && p->life>=0 && p->style<4);
                if (a>0) {
                    double x=p->dx*p->radius*.8,y=p->dy*p->radius*.8;
                    assert(fabs(x)<49 && fabs(y)<42);
                    assert(x<6 || y<21);
                }
            }
            ++frames;
        }
    }
    assert(retries>100 && resumed>100 && quiet>5000 && serial>40000);
    printf("PASS 7200 simulated seconds, %u active draws, %u idle ticks, %u silent/missing, %u reopen events, %u source returns, %u births\n",
           frames,stops,quiet,retries,resumed,serial);
}
int main(void) {geometry();duration();return 0;}
