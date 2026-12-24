// Deterministic paired policy replay, not a UIKit simulator. A case is one
// synthetic lifecycle of a representative control. Both versions see the
// same input, including late progress and an optional cancelled swipe.
#include "../Common/Surface55.h"
#include "../Common/VideoPresentation.h"
#include "../Common/ConnectionLifecycle.h"
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
static uint64_t mix(uint64_t x){
    x+=UINT64_C(0x9e3779b97f4a7c15);
    x=(x^(x>>30))*UINT64_C(0xbf58476d1ce4e5b9);
    x=(x^(x>>27))*UINT64_C(0x94d049bb133111eb);
    return x^(x>>31);
}
static uint64_t scaled(double v){return (uint64_t)(v*65535+.5);}
int main(int argc,char **argv){
    assert(argc==3);
    uint64_t start=strtoull(argv[1],0,10), n=strtoull(argv[2],0,10);
    uint64_t digest=0, counters[17]={0};
    for(uint64_t i=start;i<start+n;i++){
        uint64_t x=mix(i),y=mix(x);
        bool capture=i&1,split=i&2,single=x&1, cancel=x&2,interactive=x&4;
        double height=568+((x>>16)&511),travel=-height*((x>>25)&1023)/3000.;
        double velocity=(int)(y&4095)-2700;
        bool commit=CCVEndDismiss(!cancel,travel,velocity,height);
        int hz=(y&4096)?120:60;
        int knots=CCPTrackSteps(false,hz,capture);
        double p=((y>>14)&1023)/1023.;
        double early=(x&8)?NAN:((x&16)?1:p);
        // v54 chooses alpha 1 if no valid progress has arrived and large
        // clips are ungated. Counts refer to model targets, not pixels.
        bool tracking=isfinite(early) && early>=0 && early<1;
        CCGGate old={CCGOpening,tracking?CCGVisibility(early):1,tracking};
        CCGGate now=CCGEntry55(true,early);
        double a0=single?old.alpha:1, b0=CCGSurface55(now,false,1);
        counters[capture]++;counters[2+split]++;
        counters[4]+=!tracking && a0>0;
        counters[5]+=!tracking && b0>0;
        if(!tracking){CCGUpdate55(&now,1);assert(now.alpha==0);}
        double mid=((x>>36)&1023)/1024.;
        CCGReadGate(&old,mid,false); CCGUpdate55(&now,mid);
        assert(fabs(now.alpha-((!(isfinite(early) && early<.999) && mid>=.999)?0:CCGVisibility(mid)))<1e-12);
        old=now=(CCGGate){CCGShown,1,false};
        assert(CCGSurface55(now,true,1)==0);
        bool same=y&8192,live=x&32,expanded=x&64,closing=x&128;
        double w=62+((x>>8)&255),h=76+((y>>32)&255);
        double offset=(y&1)?.0:((y>>24)&255)/64.;
        bool ready=CCPFitReturn55(closing,same,expanded,w,h+offset,w,h);
        assert(ready==(closing && same && !expanded && offset<.5));
        counters[6]+=(!split && ready);
        // In v54 expansion removes every clip. In v55 only changed or
        // detached hosts need remounting. Loss of the window clears both.
        counters[7]++;counters[8]+=!(same && live);
        double side=1.44*fmax(w,h),scale=(x&256)?3:2;
        double density=CCGWheelScale55(side,scale,capture);
        assert(density>0 && density<=scale && density*side<=(capture?320.001:384.001));
        bool sampled=y&65536;
        if(sampled){CCGReadGate(&old,p,false);CCGUpdate55(&now,p);}
        double limit=CCGEdge55(travel,height);
        double drag=CCGSurface55(now,false,limit);
        assert(drag>=0 && drag<=limit && drag<=now.alpha);
        // A prediction is provisional until confirmation. A cancelled
        // native transition must return to full visibility.
        if(!commit){
            now=(CCGGate){CCGShown,1,false};old=now;
            assert(CCGSurface55(now,false,1)==1); counters[9]++;
        } else {
            counters[10]++;
            counters[11]+=(single?old.alpha:1)>0;
            counters[12]+=CCGSurface55(now,false,0)>0;
        }
        // Closing callback followed by a stale raw sample. v54 ignores
        // non-interactive updates but keeps large rims until didDismiss.
        old.stage=CCGClosing;if(!interactive)old.alpha=0;
        now=(CCGGate){CCGClosing,0,false};
        double late=(y&32768)?1:mid;
        CCGReadGate(&old,late,interactive);CCGUpdate55(&now,late);
        double before=single?old.alpha:1,after=CCGSurface55(now,false,1);
        counters[13]+=before>0;counters[14]+=after>0;
        counters[15]+=capture && before>0;counters[16]+=capture && after>0;
        assert(after==0);
        digest^=mix(i^((uint64_t)knots<<57)^(scaled(a0)<<41)^(scaled(b0)<<24)^
                    (scaled(drag)<<8)^scaled(before)^((uint64_t)ready<<61)^scaled(density));
    }
    printf("%" PRIu64 " %" PRIu64,start,n);
    for(int k=0;k<17;k++)printf(" %" PRIu64,counters[k]);
    printf(" %016" PRIx64 "\n",digest);
}
