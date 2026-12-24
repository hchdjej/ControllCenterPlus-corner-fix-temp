// The 600 Hz deltas are from two screen recordings. States, tap times,
// dispatch delays and output frames below are synthesized on the host.
#include <assert.h>
#include <stdio.h>
#include "../Common/VideoPlan.h"
#include "../Common/VolumeDismiss.h"
#include "../Common/PowerSync.h"
#include "Timing39.h"
static void replay(const uint8_t *delta,unsigned len) {
    unsigned samples=0,changes=0,stale=0,held=0,heat=0,reversals=0;
    for (unsigned phase=0;phase<128;phase++)
    for (unsigned capture=0;capture<2;capture++)
    for (unsigned saving=0;saving<2;saving++) {
        CCVRequest r={.ready=0x7fff,.movie=0x7fff,.compact=0x7ff0,.settled=true};
        for(int i=0;i<CCVCount;i++) r.sources[i]=CCVBit(i);
        if(phase&1) r.sources[3]=r.sources[0];
        CCVTransition transition={0};CCVVolumeDismiss exit={0};
        CCVMoveTo(&transition,CCVPresented);
        uint64_t old=transition.generation;
        bool actual=saving,button=!saving,ctrl=!saving;
        unsigned ticks=0,prior=0;
        for (unsigned i=0;i<len;i++) {
            ticks+=delta[i];
            unsigned t=ticks+phase*17,local=t%1480;
            if(local>=1200 && !exit.held) {
                assert(CCVHoldVolume(&exit,CCVPresented,true,false,true,CCVRemoteMovie));
                CCVMoveTo(&transition,CCVClosing);
            } else if(local<1200 && exit.held) {
                assert(CCVReleaseVolume(&exit,true)==CCVRemoteMovie);
                CCVMoveTo(&transition,CCVPresented);reversals++;
                assert(!CCVCurrentWork(transition,old));old=transition.generation;
            }
            if (t/2050!=prior) {
                prior=t/2050;changes++;
                // Reproduce a stale off indication before each of the next presses.
                ctrl=button=false;
                CCPPowerRepair p=CCPPowerCompare(true,true,actual,true,ctrl,button);
                if(p.controller) ctrl=actual;
                if(p.button) button=actual;
                assert(ctrl==actual && button==actual);
                actual=!button;
                stale+=p.button;
                if (exit.held) held++;
            }
            assert(CCPPowerHighlight(8,actual,button)==actual);
            bool recording=capture ^ ((t/761)&1);
            bool hot=local>=1310 && local<1375;
            CCVEnvironment e={true,recording,actual,hot,false};
            CCVPlan p=CCVAllocate(e,&r);
            if (hot){assert(!p.total && !p.live);heat++;}
            else assert(p.live==r.ready && p.total==(unsigned)(15-(phase&1)));
            assert(p.full<=4);
            for(int k=0;k<15;k++) {
                unsigned rate=CCVDeliveryRate(e,k,false,p.total);
                assert(!hot || !rate);
                assert(!actual || rate<=(k?12u:20u));
                assert(rate<=30);
            }
            r.running=p.live;samples++;
        }
        CCVMoveTo(&transition,CCVHidden);
        CCVReleaseVolume(&exit,false);
        assert(!exit.held && !CCVCanLayout(transition) && !transition.wakePending);
    }
    assert(held && changes && stale && heat && reversals);
    printf("PASS %u input timestamps, %u simulated steps, %u power changes (%u while held), %u stale OFF repairs, %u reversals, %u simulated hot steps without readers\n",
          len,samples,changes,held,stale,reversals,heat);
}
int main(void) {
    replay(ticks0,sizeof ticks0);
    replay(ticks1,sizeof ticks1);
}
