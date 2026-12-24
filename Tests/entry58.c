#include "../Common/GlowEntry58.h"
#include <assert.h>
#include <stdlib.h>
#include <stdio.h>
#include <inttypes.h>

// The two phases have different policies. Compare the actual close with
// 57, including malformed values, rather than reimplementing its rules.
static uint32_t seed=0xe5815acc;
static uint32_t randomStep58(void) {
    seed^=seed<<13;seed^=seed>>17;seed^=seed<<5;
    return seed;
}
static int same(G57Motion a,G57Motion b) {
    return a.phase==b.phase && a.limit==b.limit && a.moved==b.moved && a.interactive==b.interactive;
}
static double sample58(void) {
    uint32_t x=randomStep58();
    switch (x&31) {
        case 0:return NAN;
        case 1:return INFINITY;
        case 2:return -1;
        case 3:return 1.01;
        case 4:case 5:return 1.;
        case 6:case 7:return 0;
        default:return (double)(x%100001)/100000.;
    }
}
int main(int argc,char **argv) {
    int n=argc==2?atoi(argv[1]):50000;
    assert(n>=1 && n<=10000000);
    uint64_t up=0,down=0,stall=0,rejected=0;
    for(int j=0;j<n;j++) {
        G58Pull d={.finger=true,.descending=true};
        G57Motion s=G57Begin(true,true);
        // Move the finger at different speeds. Native controls already own
        // their visual opacity. Do not add a second wait for the decoration.
        s.limit=1;
        double p=.004;
        int steps=3+(randomStep58()%19);
        for(int f=0;f<steps;f++){
            p=fmin(1.,p+((randomStep58()%8000)+1.)/100000.);
            s=G58Read(s,&d,p,true);assert(s.limit==1);up++;
            assert(same(s,G58Read(s,&d,p,true)));stall++;
        }
        // Once the pull has reached its peak, retraction may not brighten it.
        s=G58Read(s,&d,1.,true);assert(s.limit==1);
        for(int f=0;f<=steps;f++){
            double last=s.limit;
            s=G58Read(s,&d,1.-f/(double)steps,true);
            assert(s.limit<=last && s.limit>=0);
        }
        assert(s.limit==0);
        assert(!G58Read(s,&d,1.,false).limit && !G58Read(s,&d,1.,true).limit);
        s=G58Read(s,&d,0,false);assert(s.phase==G57Sealed && !s.limit);
        for(int f=0;f<4;f++){
            assert(same(s,G58Read(s,&d,sample58(),f%2)));rejected++;
        }
        // A fresh, active pull has no state left over from the last close.
        d=(G58Pull){0};s=G57Begin(true,true);
        s=G58Read(s,&d,.12,true);assert(s.limit==0);
        s=G58Read(s,&d,1,true);assert(s.limit==1);
        // Cold programmatic target, no gesture: no detached border.
        d=(G58Pull){0};s=G57Begin(true,false);
        s=G58Read(s,&d,1,false);assert(s.limit==0);
        s=G57Begin(false,j%2);
        G57Motion ref=s;
        for(int f=0;f<24;f++){
            double x=sample58();bool i=randomStep58()&1;
            s=G58Read(s,&d,x,i);ref=G57Read(ref,x,i);
            assert(same(s,ref));down++;
        }
    }
    printf("PASS %d sequences, %" PRIu64 " increasing samples, %" PRIu64 " repeats, %" PRIu64 " rejected post-close values, %" PRIu64 " close comparisons matching 57.\n",n,up,stall,rejected,down);
}
