#include "../Common/CCPMContinuity.h"
#include "../MusicPlus/CCPMTimebase.h"
#include <assert.h>
#include <stdio.h>
int main(void) {
    unsigned count=0,restores=0;
    for (int i=0;i<64;i++){
        const bool v=i&1,detached=i&2,inside=i&4,screen=i&8,moving=i&16,picker=i&32;
        bool resume=CCPMCanReattach(v,detached,inside,screen,moving,picker);
        if(resume) {assert(!v && screen && !picker && !moving && (inside||detached));restores++;}
        count++;
    }
    assert(restores==3);
    assert(!CCPMMissedClock(false,10,12) && !CCPMMissedClock(true,10,10.75) && CCPMMissedClock(true,10,11));
    assert(!CCPMCanUseRate(NAN,10,11) && !CCPMCanUseRate(1,0,1) && !CCPMCanUseRate(1,50,60));
    assert(CCPMCanUseRate(1.5,790000000,790000001) && CCPMCanUseRate(0,1768307200,790000001));
    CCPMTimebase song={.playing=true,.rate=1,.duration=240,.baseElapsed=22,.baseTime=9,
                       .transitionProgressGuardUntil=10.35};
    double pending=0;
    assert(CCPMPlayingUpdate(&song,false,false,&pending,10.1)==CCPMPlayDeferPause);
    assert(CCPMPlayingUpdate(&song,true,false,&pending,10.2)==CCPMPlayUnchanged);
    assert(CCPMPlayingUpdate(&song,false,false,&pending,10.36)==CCPMPlayChange);
    pending=10.8;
    assert(CCPMPlayingUpdate(&song,false,false,&pending,10.15)==CCPMPlayChange);
    assert(fabs(CCPMPredicted(&song,10.25)-23.25)<.0001);
    unsigned rendered=0,deferred=0;
    double last=0;
    for(int i=0;i<216000;i++) {
        double t=3+i/30.;
        double deadline=t+((i%10)<4?.001:.02);
        if(CCPMDeferPaint(true,t,deadline,last)) { deferred++;continue; }
        assert(!last || t-last<.067);
        last=t;rendered++;
        assert(!CCPMDeferPaint(false,t,deadline,last));
    }
    assert(deferred && rendered+deferred==216000);
    printf("PASS %u panel cases, clock and metadata fallback, 2 simulated hours at 30 Hz, %u paints and %u deferred decorations under forced lateness\n",count,rendered,deferred);
}
