// Deterministic host simulation, no UIKit or screen capture. Every case has
// a distinct 64-bit index. Sharding does not change its inputs or checksum.
#include "../Common/ConnectionInteraction.h"
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <errno.h>

static uint64_t mix(uint64_t n) {
    n+=UINT64_C(0x9e3779b97f4a7c15);
    n=(n^(n>>30))*UINT64_C(0xbf58476d1ce4e5b9);
    n=(n^(n>>27))*UINT64_C(0x94d049bb133111eb);
    return n^(n>>31);
}
static uint64_t number(const char *s) {
    char *end=NULL;
    errno=0;
    unsigned long long n=strtoull(s,&end,10);
    if (errno || *s=='-' || end==s || *end) exit(2);
    return n;
}
#define REQUIRE(ok) do { if (!(ok)) { \
    fprintf(stderr,"Failure at case %" PRIu64 " line %d: %s\n",idx,__LINE__,#ok); return 1; \
} } while (0)
static bool unit(double x) { return x>=0 && x<=1; }
int main(int argc,char **argv) {
    if (argc!=3) return 2;
    uint64_t first=number(argv[1]),count=number(argv[2]);
    if (!count || first>UINT64_MAX-count) return 2;
    uint64_t signature=0,completed=0,reversals=0,late=0,landscapes=0,recorded=0;
    CCRect cells[6];
    for (int k=0;k<6;k++) cells[k]=(CCRect){38+190*(k%2),184+95*(k/2),177,81};
    for (uint64_t idx=first;idx<first+count;idx++) {
        uint64_t a=mix(idx),b=mix(a);
        int selected=(a>>32)%6,hz=60+30*((a>>40)%3),missed=(a>>8)%12;
        CCRect tile=cells[selected],glyph={tile.x+11,tile.y+11,58,58};
        double tx=tile.x+tile.width*((b&65535)/65536.);
        double ty=tile.y+tile.height*(((b>>16)&65535)/65536.);
        int k=CCPPressedCell(cells,tx,ty);
        REQUIRE(k==selected);
        bool recording=(a>>61)&1;
        recorded+=recording;
        bool opening=(a>>59)&1;
        int steps=CCPTrackSteps(opening,hz,recording);
        REQUIRE(steps>0 && steps<=CCPMaxSteps);
        REQUIRE(steps==(opening?26:21)*((recording || hz==60)?1:2));
        int job=(a>>44)%15;
        double budget=((b>>18)%24000)/1000000.;
        double idle=((a>>29)%1100)/1000.;
        CCPIdleAction action=CCPIdleStep(job,idle,budget,true,recording,false);
        REQUIRE((action==CCPCopyIdle)==(job<2*CCPCount &&
                                        idle>=.08 && idle<.90 && budget>=(recording?.007:.005)));
        REQUIRE(CCPIdleStep(job,idle,budget,true,recording,true)==CCPStopIdle);
        int held=121+(int)((a>>24)%450),lag=(b>>44)%200;
        double end=1+held*.001;
        REQUIRE(CCPFreshPress(1,end,end+lag*.001)==(lag<=100));
        REQUIRE(CCPFreshPress(1,0,end));
        bool landscape=a&1;
        landscapes+=landscape;
        double w=320+(a>>12)%143,h=w*(1.7+((b>>33)%580)*.001);
        CCPExpandedLayout expected=CCPInitialLayout((CCRect){0,0,landscape?h:w,landscape?w:h});
        CCPExpandedLayout l=expected;
        double displacement=(((int)(a&65535)-32768)/32768.)*l.panel.width*(landscape?.065:.1325);
        for (int i=0;i<6;i++) l.slot[i].x+=displacement;
        REQUIRE(CCPFitExpandedGrid(&l));
        REQUIRE(fabs(l.slot[k].x-expected.slot[k].x)<=.500001);
        REQUIRE(l.slot[k].y==expected.slot[k].y);
        // Sample the opening on the displayed clock, with a variable setup
        // delay. Reverse there or close from a completely opened panel.
        CCPPlayback clock={.duration=CCPFlightDuration(0,true)};
        double submitted=end+((b>>30)%161)*.001;
        CCPMarkSubmitted(&clock,submitted);
        double epoch=submitted+.003,elapsed=((b>>20)%40+missed+((a>>44)&255)/256.)/hz;
        double now=epoch+elapsed;
        CCPResolveEpoch(&clock,epoch,now,now+.002);
        double t=CCPPlaybackFraction(clock,now);
        REQUIRE(unit(t) && fabs(t-fmin(elapsed/clock.duration,1))<1e-10);
        double p=CCPFlightProgress(0,true,t*clock.duration,clock.duration);
        REQUIRE(unit(p));
        double press=CCPHoldAmount(held*.001);
        CCPFlightFrame f=CCPFlightAt(tile,glyph,l.panel,l.slot[k],p,true,press);
        REQUIRE(CCPFlightRectOK(f.panel) && CCPFlightRectOK(f.icon));
        REQUIRE(f.icon.x>=f.panel.x-1e-7 && f.icon.y>=f.panel.y-1e-7 &&
            f.icon.x+f.icon.width<=f.panel.x+f.panel.width+1e-7 &&
            f.icon.y+f.icon.height<=f.panel.y+f.panel.height+1e-7);
        REQUIRE(unit(f.label) && unit(f.siblings));
        int j=(int)((b>>50)%6);
        CCPReveal face=CCPRevealAt(f,l.slot[j],p,k==j);
        REQUIRE(unit(face.icon) && unit(face.title));
        REQUIRE(k!=j || face.icon==0);
        if (p==1) REQUIRE(face.title>=.999999 && face.icon==(k!=j));
        double duration=CCPFlightDuration(p,false);
        double back=CCPFlightProgress(p,false,0,duration);
        REQUIRE(fabs(back-p)<1e-10);
        double q=CCPFlightProgress(p,false,((a>>29)%65)/(double)hz,duration);
        REQUIRE(q>=0 && q<=p);
        REQUIRE(CCPFlightProgress(p,false,duration,duration)==0);
        reversals+=p>0 && p<1;
        late+=missed>0;
        // Route a touch, reject stale events, then finish a real close with
        // a finite retry budget even when all notifications have been lost.
        bool moving=(a>>56)&1,same=(a>>57)&1;
        REQUIRE(CCPHandOffOnTouch(true,p==1,moving,true,same)==(same && !moving && p==1));
        REQUIRE(CCPReturnStep(false,true,false,false,true,false,0)==CCPNoChange);
        REQUIRE(CCPReturnStep(true,true,false,true,true,false,6)==CCPNoChange);
        unsigned n=0,readyAt=(a>>53)%9;
        while (CCPReturnStep(true,true,false,false,n>=readyAt,false,6-n)==CCPWaitForLayout) {
            n++;
            REQUIRE(n<=6);
        }
        REQUIRE(n==(readyAt<6?readyAt:6));
        REQUIRE(CCPReturnStep(true,true,false,false,n>=readyAt,false,6-n)==CCPReleaseGate);
        signature^=mix(idx ^ (uint64_t)(p*1e9) ^ ((uint64_t)(f.icon.x*1024)<<32)
                     ^ ((uint64_t)(q*1e8)<<16) ^ ((uint64_t)k<<60) ^ ((uint64_t)action<<40) ^ ((uint64_t)steps<<50) ^ n);
        completed++;
    }
    printf("%"PRIu64" %"PRIu64" %"PRIu64" %"PRIu64" %"PRIu64" %"PRIu64" %016"PRIx64"\n",
        first,completed,reversals,late,landscapes,recorded,signature);
}
