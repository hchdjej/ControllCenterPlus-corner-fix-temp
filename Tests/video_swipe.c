// Exercise the same transition, deadline and stale-work checks as SpringBoard.
// Time is a synthetic monotonic clock. No video, phone, GPU or OS is emulated.
#include "../Common/VideoTransition.h"
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <pthread.h>
#include <assert.h>
enum {Threads=8};
typedef struct {
    uint64_t start,end,recording,abandoned,reversed,lock,late,wakes,starts,hash;
} Slice;
static inline uint64_t mix(uint64_t a) {
    a=(a^(a>>30))*UINT64_C(0xbf58476d1ce4e5b9);
    a=(a^(a>>27))*UINT64_C(0x94d049bb133111eb);
    return a^(a>>31);
}
// Keep the compiled transition checks separate from the expected results.
static __attribute__((noinline)) CCVStartDecision decision(CCVTransition *s, CCVEnvironment e,
                                                             uint64_t now,unsigned used) {
    return CCVNextPlayer(s,e,now,used);
}
static __attribute__((noinline)) bool step(CCVTransition *s,CCVPhase phase) {
    return CCVMoveTo(s,phase);
}
static __attribute__((noinline)) CCVPhase finish(CCVTransition *s,uint64_t token,bool cancel) {
    CCVPhase p=CCVCompletionPhase(*s,token,cancel);
    step(s,p);
    return s->phase;
}
static __attribute__((noinline)) bool lateWake(CCVTransition *s,uint64_t token) {
    return CCVConsumeWake(s,token);
}
static void *swipes(void *raw) {
    Slice z=*(Slice *)raw;
    CCVTransition flow={0};
    for(uint64_t k=z.start;k<z.end;k++) {
        // Pairs use the same gesture with and without the capture flag.
        uint64_t r=mix((k>>1)+UINT64_C(0x73ab163215c4d9ef));
        CCVEnvironment e={true,k&1,(r&15)==0,((r>>4)&31)==0,((r>>9)&31)==0};
        z.recording+=e.recording;
        unsigned requested=1+((r>>14)%15);
        unsigned limit=(e.hot||e.reduce)?0:4;
        if (limit>requested) limit=requested;
        uint64_t now=(k+1)*UINT64_C(10000000000);
        const unsigned pattern=(unsigned)((r>>25)&7);
        assert(flow.phase==CCVHidden && !flow.wakePending && flow.nextStartNS==0);
        assert(step(&flow,CCVOpening));
        uint64_t opening=flow.generation;
        assert(CCVCanLayout(flow));
        assert(decision(&flow,e,now,0)==CCVDefer);
        now+=((r>>33)&1023)*1000000;
        if (pattern==0 || pattern==1) {
            // A partial pull was cancelled, then started again quickly.
            assert(finish(&flow,opening,true)==CCVHidden);
            z.abandoned++;
            assert(!CCVCurrentWork(flow,opening));
            assert(step(&flow,CCVOpening));
            assert(finish(&flow,opening,false)==CCVOpening);
            opening=flow.generation;
        }
        assert(finish(&flow,opening,false)==CCVPresented);
        assert(!CCVCurrentWork(flow,opening));
        uint64_t live=flow.generation;
        unsigned used=0;
        for (;;) {
            CCVStartDecision result=decision(&flow,e,now,used);
            if (used>=limit) {
                if (used==requested && requested<CCVLimit(e)) break;
                assert(result==CCVDefer);
                break;
            }
            assert(result==CCVStart);
            used++;z.starts++;
            if (used>=requested || used>=limit) break;
            assert(decision(&flow,e,now,used)==CCVSchedule);
            assert(decision(&flow,e,now,used)==CCVDefer);
            uint64_t spacing=(e.recording||e.saving)?33333334:16666667;
            // Close before a queued second player could start.
            if (pattern==2 || pattern==3) break;
            now+=spacing+(r%1200000);
            assert(lateWake(&flow,live));z.wakes++;
            assert(!lateWake(&flow,live));
            assert(!flow.wakePending);
        }
        assert(used<=limit);
        if (pattern==4) {
            // The panel remains open and capture conditions change.
            CCVEnvironment change=e;change.recording=!e.recording;
            assert(CCVLimit(change)==((e.hot||e.reduce)?0u:4u));
            if (used>CCVLimit(change)) used=CCVLimit(change);
            change.hot=true;
            assert(decision(&flow,change,now+100000000,0)==CCVDefer);
        }
        bool wasQueued=flow.wakePending;
        if (pattern==5) {
            assert(step(&flow,CCVHidden));z.lock++;
        } else {
            assert(step(&flow,CCVClosing));
            uint64_t end=flow.generation;
            assert(!CCVCurrentWork(flow,live));
            assert(decision(&flow,e,now+100000000,0)==CCVDefer);
            if (pattern==6 || pattern==7) {
                // Either a completion reports cancellation or a second
                // viewWillAppear arrives before the dismiss completion.
                if (pattern==6) assert(finish(&flow,end,true)==CCVPresented);
                else {
                    assert(step(&flow,CCVOpening));
                    assert(finish(&flow,end,false)==CCVOpening);
                    assert(finish(&flow,flow.generation,false)==CCVPresented);
                }
                assert(!lateWake(&flow,live));
                z.reversed++;
                assert(step(&flow,CCVClosing));
                end=flow.generation;
            }
            assert(finish(&flow,end,false)==CCVHidden);
        }
        assert(!lateWake(&flow,live));
        z.late+=wasQueued;
        assert(!CCVCurrentWork(flow,live));
        assert(finish(&flow,opening,false)==CCVHidden);
        assert(decision(&flow,e,now+200000000,0)==CCVDefer);
        z.hash=mix(z.hash^r^flow.generation^((uint64_t)used<<48));
    }
    *(Slice *)raw=z;
    return NULL;
}
static void edges(void) {
    CCVTransition s={0};CCVEnvironment e={true,false,false,false,false};
    assert(!step(&s,CCVClosing));
    step(&s,CCVPresented);
    assert(decision(&s,e,0,0)==CCVStart);
    assert(decision(&s,e,16666666,1)==CCVSchedule);
    uint64_t old=s.generation;
    step(&s,CCVClosing);step(&s,CCVOpening);step(&s,CCVPresented);
    assert(decision(&s,e,1000,1)==CCVSchedule);
    assert(!lateWake(&s,old) && s.wakePending);
    assert(lateWake(&s,s.generation));
    assert(decision(&s,e,16666667,1)==CCVStart);
    step(&s,CCVHidden);step(&s,CCVPresented);
    e.recording=true;
    assert(decision(&s,e,0,0)==CCVStart);
    assert(decision(&s,e,33333333,1)==CCVSchedule);
    assert(lateWake(&s,s.generation));
    assert(decision(&s,e,33333334,1)==CCVStart);
    assert(decision(&s,e,66666668,2)==CCVStart);
    assert(decision(&s,e,100000002,3)==CCVStart);
    assert(decision(&s,e,133333336,4)==CCVDefer);
}
int main(int argc,char **argv) {
    edges();
    uint64_t n=argc>1?strtoull(argv[1],NULL,10):100000;
    if (!n || n>1500000000ULL) return 2;
    Slice a[Threads]={0},sum={0};pthread_t t[Threads];
    for (int i=0;i<Threads;i++) {
        a[i].start=i*n/Threads;a[i].end=(i+1)*n/Threads;
        if (pthread_create(t+i,NULL,swipes,a+i)) return 3;
    }
    for(int i=0;i<Threads;i++) {
        if (pthread_join(t[i],NULL)) return 4;
        sum.recording+=a[i].recording;sum.abandoned+=a[i].abandoned;
        sum.reversed+=a[i].reversed;sum.lock+=a[i].lock;
        sum.late+=a[i].late;sum.wakes+=a[i].wakes;
        sum.starts+=a[i].starts;sum.hash^=a[i].hash;
    }
    assert(sum.recording==n/2);
    printf("PASS swipe sequences=%"PRIu64" normal=%"PRIu64" capture=%"PRIu64" cancelledOpen=%"PRIu64
        " reversedClose=%"PRIu64" lock=%"PRIu64" staleWakesRejected=%"PRIu64
        " consumedWakes=%"PRIu64" starts=%"PRIu64" checksum=%016"PRIx64"\n",
        n,n-sum.recording,sum.recording,sum.abandoned,sum.reversed,sum.lock,sum.late,sum.wakes,sum.starts,sum.hash);
}
