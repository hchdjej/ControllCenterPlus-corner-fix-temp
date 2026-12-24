#include <assert.h>
#include <stdio.h>
#include "../MusicPlus/CCPMCompatibility.h"
#include "../MusicPlus/CCPMTimebase.h"
#include "../MusicPlus/CCPMSessionPolicy.h"
#include "../Common/CCPMContinuity.h"

int main(void) {
    const double now=798000012;
    double stamps[]={798000011,1776307211,1776307211000.,798000011000.};
    for (unsigned i=0;i<4;i++) {
        double t=CCPMStamp102(stamps[i]);
        assert(CCPMCanUseRate(1.5,t,now));
        assert(CCPMTimeSinceMetadata(t,now)==1);
    }
    assert(!CCPMStamp102(NAN) && !CCPMStamp102(-1));
    assert(CCPMPosition102(-1,.25,180,false)==45);
    assert(CCPMPosition102(8,.25,180,false)==8);
    assert(CCPMPosition102(-1,.25,180,true)<0);
    assert(CCPMPosition102(-1,1.2,120,false)<0);
    assert(CCPMPosition102(-1,NAN,120,false)<0);
    assert(!CCPMSeekAvailable(true,true,false,0));
    assert(CCPMAdvancing102(120,121.5,1.5,1));
    assert(CCPMAdvancing102(120,123,1.5,2));
    assert(!CCPMAdvancing102(120,120,1.5,1));
    assert(!CCPMAdvancing102(120,172,1.5,1));
    assert(!CCPMAdvancing102(120,119,1.5,1));
    assert(!CCPMAdvancing102(120,130,10,1));
    assert(!CCPMAdvancing102(-1,.5,1.5,1));
    CCPMObservation102 o={0};
    CCPMObserve102(&o,1,2,1,true);
    assert(!o.moving && !o.stopped);
    CCPMObserve102(&o,2.5,3.5,1,false);
    assert(o.moving);
    CCPMObserve102(&o,4,3.5,1,false);
    assert(!o.moving && !o.stopped);
    CCPMObserve102(&o,5.5,3.5,1,false);
    assert(o.stopped);
    CCPMObserve102(&o,7,5,1,true);
    assert(!o.moving && !o.stopped);
    CCPMObserve102(&o,8.5,-1,1,false);
    assert(!o.at);
    CCPMDelta102 d={.sameApp=true};
    assert(CCPMCanMerge102(d)); // cover or progress only
    d.skipping=true;
    assert(!CCPMCanMerge102(d));
    d.skipping=false; d.hasTitle=true;
    assert(!CCPMCanMerge102(d));
    d.sameTitle=true;
    assert(CCPMCanMerge102(d));
    d.conflictingDuration=true;
    assert(!CCPMCanMerge102(d));
    d.sameID=true;
    assert(CCPMCanMerge102(d));
    d.newApp=true;
    assert(!CCPMCanMerge102(d));
    d.newApp=false; d.liveChanged=true;
    assert(!CCPMCanMerge102(d));
    d.liveChanged=false; d.conflictingID=true;
    assert(!CCPMCanMerge102(d));
    d.conflictingID=false; d.conflictingText=true;
    assert(!CCPMCanMerge102(d));
    puts("PASS Music Plus 102 partial updates, item and app changes, streams, timestamps and progress");
}
