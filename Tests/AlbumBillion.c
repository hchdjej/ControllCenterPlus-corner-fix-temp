// Stress the same scalar decisions compiled into MusicPlus. No iOS or FFT emulator.
#include "../MusicPlus/AlbumSignal.h"
#include "../Common/CCPMMotion.h"
#include <stdio.h>
#include <stdlib.h>
#include <inttypes.h>

static inline uint64_t mix(uint64_t z) {
    z=(z^(z>>30))*UINT64_C(0xbf58476d1ce4e5b9);
    z=(z^(z>>27))*UINT64_C(0x94d049bb133111eb);
    return z^(z>>31);
}
int main(int argc,char **argv){
    uint64_t N=argc==2?strtoull(argv[1],NULL,10):UINT64_C(1000000000);
    uint64_t errors=0,seen[5]={0},spawned=0,hash=0,reopened=0,capture=0,steps=0;
    static const double inputs[]={0,.0005,.004,.01,.03,.1,.3,.65,.9,1,1.1,-1,NAN,INFINITY,.05,.14};
    static const double rates[]={0,60,120,300,29,301,30,NAN};
    static const uint64_t ages[]={0,1,119,120,121,799,800,801,5000,UINT64_MAX,56,63,101,250,1500,8};
    #pragma omp parallel for schedule(static) reduction(+:errors,seen[:5],spawned,reopened,capture,steps) reduction(^:hash)
    for(uint64_t i=0;i<N;i++) {
        uint64_t bits=mix(i+UINT64_C(0x12344e21));
        uint64_t now=100000+i,span=(bits>>16)&2047,age1=ages[bits&15],age2=ages[(bits>>4)&15];
        uint64_t a=now-age1,b=now-age2;
        bool active=(bits>>27)&1;
        double x=inputs[(bits>>8)&15],y=inputs[(bits>>12)&15],bpm=rates[(bits>>28)&7];
        enum CCPMSource s=CCPMSelectSource(active,now,now-span,a,x,b,y,bpm);
        unsigned expected=0;
        if(active){
            if(age1<=span && age1<121 && isfinite(x) && x>0 && x<=1) expected=1;
            else if(age2<=span && age2<121 && isfinite(y) && y>0 && y<=1) expected=2;
            else if((age1<=span && age1<801)||(age2<=span && age2<801)) expected=3;
            // No measured packet must always produce waiting, even with BPM.
        }
        unsigned cap=(bits>>31)&63;
        double pk=s==CCPMDirect?x:s==CCPMWave?y:0;
        double mean=pk*((bits>>37)&255)/255.;
        double prev=inputs[(bits>>45)&7],dt=((bits>>48)&255)/1000.;
        bool initial=(bits>>56)&1;
        double level=CCPMParticleLevel(mean,pk);
        unsigned n=CCPMSparkBudget(cap,level,prev,dt,initial);
        bool eligible=(cap>0 && cap<51 && level>=.004 &&
            (initial || (dt>=.05 && (dt>=.108-.043*level || level>prev+.05))));
        if((unsigned)s!=expected || n>cap || n>3 || (n!=0)!=eligible ||
           (!(level>=0 && level<=1)) || (n && (!active || !pk || s==3 || !s))) ++errors;
        // Repeatable half-capture workload. Test missing frames, scheduled backoff,
        // active/idle, real silence recovery, throttling and ordinary frame pacing.
        bool rec=(i&1)!=0, hot=((bits>>58)&7)==0,low=(bits>>61)&1;
        unsigned fps=CCPMFrameRate(rec,low,hot);
        unsigned delta=CCPMFrameSteps(1./fps);
        unsigned elapsed=(unsigned)((bits>>36)&4095);
        unsigned wait=(unsigned)(bits>>62);
        uint64_t deadline=now+((bits>>60)&3)-2;
        CCPMRecovery r={deadline,wait};
        bool open=CCPMReopen(&r,now,now-elapsed,active);
        if (open!=(active && elapsed>=1200 && deadline<=now) ||
            (open && (r.due-now!=(2000ULL<<wait) || CCPMReopen(&r,now+350,now-elapsed,true))) ||
            CCPMReopen(&r,now+701,now+701,true) || r.waits || r.due ||
            fps*delta!=60 || (hot?fps!=20:(low||rec?fps!=30:fps!=60))) errors++;
        capture+=rec;reopened+=open;steps+=delta;
        seen[s]++;spawned+=n;
        hash^=mix((i<<9)|(n<<4)|s);
    }
    printf("cases=%"PRIu64" errors=%"PRIu64" waiting=%"PRIu64" primary=%"PRIu64" waveform=%"PRIu64
           " silence=%"PRIu64" track_bpm=%"PRIu64" spawn_budget=%"PRIu64" digest=%016"PRIx64"\n",
            N,errors,seen[0],seen[1],seen[2],seen[3],seen[4],spawned,hash);
    printf("recording=%"PRIu64" normal=%"PRIu64" stale_reopen=%"PRIu64" filter_steps=%"PRIu64"\n",
           capture,N-capture,reopened,steps);
    return errors || !N || N!=seen[0]+seen[1]+seen[2]+seen[3]+seen[4];
}
