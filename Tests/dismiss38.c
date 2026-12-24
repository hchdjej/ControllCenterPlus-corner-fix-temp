#include "../Common/VolumeDismiss.h"
#include <assert.h>
#include <stdio.h>
int main(void) {
    CCVVolumeDismiss v={0};
    unsigned cases=0;
    for(unsigned m=0;m<1024;m++){
        CCVPhase phase=(CCVPhase)(m&3);
        int enabled=!!(m&4),expanded=!!(m&8),visible=!!(m&16),cancel=!!(m&32);
        unsigned grant=(m>>6)&3;
        bool remote=grant==1||grant==2;
        bool expected=enabled && !expanded && (visible || remote) && (phase==CCVPresented||phase==CCVClosing);
        assert(CCVHoldVolume(&v,phase,enabled,expanded,visible,grant)==expected);
        if(expected){
            uint64_t old=v.epoch;
            assert(!CCVHoldVolume(&v,CCVClosing,1,0,1,CCVRemoteOff));
            assert(v.held && v.epoch==old);
            assert(!CCVReleasePending(v,old,CCVClosing));
            assert(CCVReleasePending(v,old,CCVPresented));
            assert(CCVReleaseVolume(&v,cancel)==(cancel && remote?grant:0));
            assert(!v.held && !v.resumeGrant);
            assert(CCVHoldVolume(&v,CCVPresented,1,0,1,0));
            assert(!CCVReleasePending(v,old,CCVPresented));
            CCVReleaseVolume(&v,false);
        }
        assert(!v.held);
        cases++;
    }
    for(int a=0;a<4;a++) for(int b=0;b<4;b++) for(int phase=0;phase<4;phase++)
      for(int manual=0;manual<2;manual++)for(int expanded=0;expanded<2;expanded++){
        assert(CCVTransientTile(a,b,phase,manual,expanded)==
          ((a==1||a==2)&&b==3&&phase==2&&!manual&&!expanded));
        cases++;
      }
    CCVTransition flow={0};
    for(unsigned i=0;i<100000;i++){
        CCVMoveTo(&flow,CCVOpening);CCVMoveTo(&flow,CCVPresented);
        assert(CCVHoldVolume(&v,flow.phase,true,false,true,CCVRemoteMovie));
        CCVMoveTo(&flow,CCVClosing);
        uint64_t old=flow.generation;
        bool back=i%2;
        CCVPhase next=CCVCompletionPhase(flow,old,back);
        assert(next==(back?CCVPresented:CCVHidden));
        CCVMoveTo(&flow,next);
        assert(CCVReleaseVolume(&v,back)==(back?CCVRemoteMovie:CCVRemoteOff));
        assert(CCVCompletionPhase(flow,old,!back)==next);
    }
    printf("PASS %u volume transition cases, 50000 closes and 50000 cancellations with stale completions\n",cases);
}
