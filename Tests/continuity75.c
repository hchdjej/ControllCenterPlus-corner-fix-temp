#include "../Common/CCPMContinuity75.h"
#include <assert.h>
#include <stdio.h>
static void transitions(unsigned hz) {
    CCPMWidthRequest r={0};
    unsigned w74=24,w75=24,prev=24,old=0,changes=0,visual=0;
    unsigned duration=hz*4/10,rest=hz/3;
    uint64_t last=1000,step=0;
    double bars[96]={0};
    for(unsigned i=0;i<24;i++)bars[i]=.03+i*.02;
    assert(CCPMSettledWidth(&r,0,24,1000)==24);
    for(unsigned pass=0;pass<2;pass++)for(unsigned i=1;i<=duration+rest;i++){
        unsigned offset=i<duration?27*i/duration:27;
        unsigned n=pass?51-offset:24+offset;
        uint64_t now=1000+(++step)*1000/hz;
        // v74 FMStableWidth plus previous caller's lastBars update.
        unsigned a=n<w74 && now>=last && now-last<150 ? w74:n;
        if(a==n)last=now;
        old+=a!=w74;w74=a;
        unsigned b=CCPMSettledWidth(&r,w75,n,now);
        if(b!=w75){changes++;assert(b==24||b==51);}
        w75=b;
        if(n!=prev){
            visual++;CCPMResizeEnvelope(bars,prev,n);
            for(unsigned j=0;j<n;j++)assert(fabs(bars[j]-(.03+.46*j/(n-1.)))<1e-10);
            prev=n;
        }
    }
    assert(w74==24 && w75==24 && changes==2 && old>changes);
    printf("PASS %u Hz 24->51->24 over 400 ms/leg. Width changes 74=%u 75=%u. Envelope clears 74=%u 75=0.\n",hz,old,changes,visual);
}
int main(void) {
    transitions(20);transitions(30);transitions(60);
    assert(CCPMBriefMove(1.,1.085)&&!CCPMBriefMove(1.,1.121)&&!CCPMBriefMove(0.,.01));
    for(unsigned n=1;n<=96;n++)for(unsigned m=1;m<=96;m++) {
        double bars[96]={0};
        CCPMResizeEnvelope(bars,m,n);
        for(unsigned i=0;i<n;i++)assert(bars[i]==0);
        for(unsigned i=0;i<m;i++)bars[i]=i+.5;
        CCPMResizeEnvelope(bars,m,n);
        for(unsigned i=0;i<n;i++)assert(isfinite(bars[i])&&bars[i]>=.5&&bars[i]<=m-.5);
    }
    CCPMPressGate gate={0};
    for(unsigned i=0;i<1000000;i++){
        unsigned k=i%3;
        bool allowed=i&1,live=i&2,interrupted=i&4;
        CCPMPressStart(&gate,k,allowed);
        if(interrupted)gate.down=0;
        assert(!CCPMPressEnd(&gate,(k+1)%3,true,true));
        assert(CCPMPressEnd(&gate,k,true,live)==(allowed&&live&&!interrupted));
        assert(!CCPMPressEnd(&gate,k,true,true));
        assert(CCPMPressEnd(&gate,k,false,live)==live);
        assert(!gate.down);
    }
    puts("PASS 9216 resizes incl. silence, 1000000 press state cases, transient and expired presentation.");
}
