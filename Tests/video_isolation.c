// A case starts from visible slots, plans playback, flips recording, and
// disables volume. Random access by index makes split runs reproducible.
#include "../Common/VideoPlan.h"
#include <assert.h>
#include <inttypes.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#ifdef NDEBUG
#error Assertions must be enabled
#endif
#include "power39.h"
enum { workers=8 };
typedef struct {
    PowerStats power;
    uint64_t start,end,capture,remote,low,allFour,prevented,shared,kept,unprepared,fallback,checksum;
} Part;
static inline uint64_t mix64(uint64_t x) {
    x=(x^(x>>30))*UINT64_C(0xbf58476d1ce4e5b9);
    x=(x^(x>>27))*UINT64_C(0x94d049bb133111eb);
    return x^(x>>31);
}
static inline unsigned count(uint16_t m){return (unsigned)__builtin_popcount(m);}
static void check(CCVRequest r,CCVEnvironment e, CCVPlan p) {
    uint16_t eligible=r.ready&r.movie;
    if (r.service) eligible&=~8;
    assert((p.live&~eligible)==0 && (p.leaders&~p.live)==0);
    unsigned aux=(unsigned)(p.grant==CCVRemoteMovie);
    assert(count(p.keys)==count(p.leaders));
    assert(count(p.fullKeys)+aux==p.full && p.full<=4);
    assert(count(p.leaders)+aux==p.total && p.total<=15);
    assert((p.grant!=CCVRemoteOff)==(r.service && r.settled && e.presented));
    if (e.hot || e.reduce || !e.presented) {
        assert(!p.live && !p.total);return;
    }
    assert(aux==(r.service && r.wantsMovie && r.settled));
    // Every eligible core control and every prepared small clip must run.
    assert(!(eligible & (15u|r.compact) & ~p.live));
    if (p.full<4) assert(p.live==eligible);
    uint16_t m=eligible;
    while (m) {
        int i=__builtin_ctz((unsigned)m);m&=m-1;
        assert(((p.live>>i)&1)==!!(r.sources[i]&p.keys));
    }
}
static void *run(void *arg) {
    Part z=*(Part*)arg;
    for (uint64_t n=z.start;n<z.end;n++) {
        uint64_t a=mix64((n>>1)+UINT64_C(0x31c0ffeef17e9801));
        uint64_t b=mix64(a+UINT64_C(0xd6e8feb861255aa9));
        CCVEnvironment e={true,n&1,(n>>1)&1,((a>>4)&63)==0,((a>>10)&63)==0};
        CCVRequest r={.settled=true,.service=(a>>16)&1,.wantsMovie=true};
        r.ready=(a>>17)&0x7fff;
        r.movie=(a>>32)&0x7fff;
        if (a&0x1000000000000ULL) {r.ready|=15;r.movie|=15;}
        if ((a>>49)%16==0) r.ready=r.movie=0x7fff;
        unsigned groups=1+(b%15);
        unsigned compact=(b>>16)&0x7ffe;
        if ((b&48)==0) compact=0;
        if ((b&48)==48) compact=0x7ffe;
        for (unsigned i=0;i<CCVCount;i++) {
            unsigned key=i<groups?i:((i*5+((b>>48)&15))%groups);
            r.sources[i]=1u<<key;
            if (r.sources[i]&compact) r.compact|=CCVBit(i);
        }
        CCVPlan p=CCVAllocate(e,&r);
        check(r,e,p);
        z.capture+=e.recording;z.remote+=r.service;z.low+=e.saving;
        z.shared+=p.leaders!=p.live;
        z.unprepared+=compact==0;
        z.fallback+=(!!e.hot || !!e.reduce);
        if ((r.ready&r.movie&15)==15 && groups>=4 && !e.hot && !e.reduce) {
            assert((p.live&7)==7 && ((p.live&8)||p.grant==CCVRemoteMovie));
            z.allFour++;
            if (e.recording) z.prevented++;
        }
        // Existing sessions may be retained on a second layout. Recording
        // must never revoke a running video merely to change its cadence.
        CCVEnvironment other=e; other.recording=!e.recording;
        r.running=p.live;
        CCVPlan q=CCVAllocate(other,&r);
        assert(q.live==p.live && q.keys==p.keys && q.grant==p.grant);
        unsigned fps=CCVDeliveryRate(e,1,false,p.total);
        if (p.total>=8 && !e.saving) {
            assert(fps==CCVDeliveryRate(e,2,false,4));
            assert(fps>=CCVDeliveryRate(e,5,false,p.total));
        }
        assert(fps<=30 && (!!fps)==(!e.hot && !e.reduce));
        CCVEnvironment toggled=e;toggled.saving=!e.saving;
        CCVPlan switched=CCVAllocate(toggled,&r);
        assert(switched.live==p.live && switched.keys==p.keys && switched.grant==p.grant);
        r.ready&=~8u;r.movie&=~8u;r.service=false;
        CCVPlan off=CCVAllocate(e,&r);
        assert(!(off.live&8) && !(p.live&~8u&~off.live));
        assert(off.grant==CCVRemoteOff);
        assert(off.full<=4 && off.total<=14);
        if (n%64==0) check(r,e,off);
        z.kept+=count(p.live&~8u);
        uint64_t sync=powerScenario(&z.power,n,b,e,p,fps);
        z.checksum+=mix64(sync^n^a^((uint64_t)p.live<<47)^((uint64_t)off.keys<<21)^q.total^fps);
    }
    *(Part*)arg=z;return NULL;
}
static void regression(void) {
    CCVRequest r={.settled=true,.movie=0x7fff,.ready=0x7fff};
    for (int i=0;i<CCVCount;i++) r.sources[i]=CCVBit(i);
    for (int mode=0;mode<4;mode++) {
        CCVEnvironment e={true,mode&1,mode&2,false,false};
        for(int proxy=0;proxy<2;proxy++) {
            r.compact=proxy?0x7ffe:0;
            for (int mask=0;mask<32768;mask++) {
                r.ready=mask;
                CCVPlan p=CCVAllocate(e,&r);
                check(r,e,p);
                if(proxy) assert(p.live==(CCVMask)mask);
                else if(mask==32767) assert(p.live==15);
            }
        }
    }
    CCVTransition tx={.phase=CCVPresented,.generation=57};
    assert(CCVReaderSilent(tx,57,false,35,35,true));
    assert(!CCVReaderSilent(tx,56,false,35,35,true));
    assert(!CCVReaderSilent(tx,57,true,35,35,true));
    assert(!CCVReaderSilent(tx,57,false,35,36,true));
    assert(!CCVReaderSilent(tx,57,false,35,35,false));
    tx.phase=CCVClosing;
    assert(!CCVReaderSilent(tx,57,false,35,35,true));
    assert(CCVCompleteCopy(5.,4.96) && !CCVCompleteCopy(5.,2.4) &&
           !CCVCompleteCopy(2.,NAN) && !CCVCompleteCopy(0.,0.));
    assert(CCVCompactTrack(448,252,20) && CCVCompactTrack(640,320,15) && CCVCompactTrack(432,768,20) && CCVCompactTrack(960,540,20) && !CCVCompactTrack(962,540,20) && !CCVCompactTrack(960,542,20));
    assert(!CCVCompactTrack(448,252,30) && !CCVCompactTrack(NAN,256,20));
    assert(CCVRetryLayer(false,true,0,.51) && CCVRetryLayer(false,false,.33,.51));
    assert(!CCVRetryLayer(true,true,1,.10));
    assert(CCVKeepReader(true,true,true) && !CCVKeepReader(true,false,true));
    for(unsigned fps=10;fps<=30;fps+=5) {
        unsigned got=0;double last=0;
        for(unsigned j=0;j<fps*10;j++) if(CCVSubmitPTS((double)j/fps,last,fps,15,j==0)) {
            got++;last=(double)j/fps;
        }
        assert(got>=95 && got<=151 && last>9.85);
    }
}
int main(int argc,char **argv) {
    regression();
    uint64_t n=argc>1?strtoull(argv[1],NULL,10):100000;
    assert(n>0 && n<=UINT64_C(1500000000) && n%2==0);
    pthread_t threads[workers];Part parts[workers]={0},total={0};
    for (int i=0;i<workers;i++) {
        parts[i].start=n*i/workers;parts[i].end=n*(i+1)/workers;
        assert(!pthread_create(&threads[i],NULL,run,parts+i));
    }
    for(int i=0;i<workers;i++){
        assert(!pthread_join(threads[i],NULL));Part p=parts[i];
        assert(p.power.checks==p.end-p.start);
        total.power.checks+=p.power.checks;
        total.power.buttonStale+=p.power.buttonStale;total.power.controllerStale+=p.power.controllerStale;
        total.power.held+=p.power.held;total.power.returning+=p.power.returning;
        total.power.batch+=p.power.batch;total.power.fromOn+=p.power.fromOn;
        printf("PASS range [%"PRIu64", %"PRIu64") hash=%016"PRIx64"\n",p.start,p.end,p.checksum);
        fflush(stdout);
        total.capture+=p.capture;total.remote+=p.remote;total.low+=p.low;total.shared+=p.shared;
        total.unprepared+=p.unprepared;total.fallback+=p.fallback;total.allFour+=p.allFour;
        total.prevented+=p.prevented;total.kept+=p.kept;total.checksum+=p.checksum;
    }
    assert(total.capture==n/2 && total.power.checks==n && total.low==total.power.fromOn);
    if (n%4==0) assert(total.power.fromOn==n/2);
    printf("PASS power cases=%"PRIu64" initially_on=%"PRIu64" initially_off=%"PRIu64
           " stale_button=%"PRIu64" stale_controller=%"PRIu64" volume_held=%"PRIu64
           " cancelled_close=%"PRIu64" eligible_discard_batches=%"PRIu64"\n",
           n,total.power.fromOn,n-total.power.fromOn,total.power.buttonStale,total.power.controllerStale,
           total.power.held,total.power.returning,total.power.batch);
    printf("PASS isolated video plans=%"PRIu64" normal=%"PRIu64" capture=%"PRIu64
           " remote=%"PRIu64" power_saving=%"PRIu64" shared=%"PRIu64
           " no_proxies=%"PRIu64" hot_or_reduce=%"PRIu64" four_distinct_core=%"PRIu64
           " four_core_while_capturing=%"PRIu64" other_slots_retained=%"PRIu64
           " dropped_on_volume_off=0 dropped_on_capture_flip=0 hash=%016"PRIx64"\n",
        n,n-total.capture,total.capture,total.remote,total.low,total.shared,
        total.unprepared,total.fallback,total.allFour,total.prevented,total.kept,total.checksum);
}
