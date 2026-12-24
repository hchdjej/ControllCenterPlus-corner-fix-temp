#include "../Common/GlowOverlay57.h"
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <inttypes.h>

// Exercise production progress handling with reproducible, irregular reversals.
// This model deliberately excludes UIKit delivery, animation cost and frame rate.
static uint32_t seed=0x56ac1639;
static uint32_t next32(void) {
    seed^=seed<<13;seed^=seed>>17;seed^=seed<<5;
    return seed;
}
static double fraction(void) {return (double)(next32()%100001)/100000.;}
static bool equal(G57Motion a,G57Motion b) {
    return a.phase==b.phase && a.limit==b.limit && a.interactive==b.interactive && a.moved==b.moved;
}
int main(int argc,char **argv) {
    int n=(argc==2?atoi(argv[1]):50000);
    assert(n>0 && n<=10000000);
    uint64_t changes=0, dark=0;
    for(int i=0;i<=100000;i++) {
        double p=i/100000.,y=G57Curve(p);
        assert(y>=0 && y<=1 && isfinite(y));
        if (i)assert(y>=G57Curve((i-1)/100000.));
        if(i<=58000)assert(y==0);
        if(i>=96000)assert(y==1);
        if(i>=58000 && i<=96000)assert(fabs(1.-y-G57Curve(1.54-p))<1e-12);
    }
    for(int j=0;j<n;j++) {
        G57Motion s=G57Begin((j&1)!=0,true);
        double last=(j&1)?0:1;
        int dir=(j&1)?1:-1;
        for(int tick=0;tick<32;tick++) {
            const double p=fraction();
            double old=s.limit;
            s=G57Read(s,p,true);
            // A lone near-1 value from dark is rejected as a stale endpoint.
            // Confirm rejection, then compare against the last accepted motion.
            if(old==0 && p>=.999) {
                assert(s.limit==0);
                continue;
            }
            if(p>last)assert(s.limit>=old);
            if(p<last)assert(s.limit<=old);
            if(p!=last && ((p>last)!=(dir>0))) {dir=-dir;changes++;}
            last=p;
            if(p<=.58){
                assert(s.limit==0);
                assert(!G57Read(s,1,true).limit && !G57Read(s,1,false).limit);
                dark++;
            }
            assert(s.limit>=0 && s.limit<=1 && isfinite(s.limit));
            assert(equal(s,G57Read(s,NAN,true)) && equal(s,G57Read(s,INFINITY,false)));
            assert(equal(s,G57Read(s,-.01,false)) && equal(s,G57Read(s,1.01,true)));
        }
        s=G57Read(s,.17,true);
        assert(s.limit==0);
        s=G57Read(s,.83,true);
        assert(s.limit>0 && s.limit<1);
        s=G57Read(s,0,false);
        assert(s.phase==G57Sealed && !s.limit);
        for(int k=0;k<4;k++)assert(equal(s,G57Read(s,fraction(),k%2)));
        uint64_t ticket=next32();
        for(int flags=0;flags<16;flags++)
            assert(G57CanFinish(ticket,ticket+!(flags&1),flags&2,flags&4,flags&8)==(flags==15));
    }
    printf("PASS overlay 57: %d sequences, %" PRIu64 " random changes of direction, %" PRIu64 " dark samples, 100001 curve points.\n",n,changes,dark);
}
