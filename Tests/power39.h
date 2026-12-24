#pragma once
#include "../Common/PowerSync.h"
#include "../Common/VolumeDismiss.h"
#include "../Common/VideoTint.h"

// UI-only model. Native iOS tap handling is a test double that inverts
// the current UI state. System permissions and notification delivery
// cannot be inferred from a host run.
typedef struct {
    uint64_t fromOn,buttonStale,controllerStale,held,returning,batch,checks;
} PowerStats;
static inline uint64_t powerScenario(PowerStats *stats,uint64_t n,uint64_t bits,CCVEnvironment e,
                                     CCVPlan p,unsigned fps) {
    // A burst of 2..9 taps. Interleave delayed readbacks, duplicate
    // notices, and an ack first noticed on the next tap itself.
    CCPPowerSequence seq={0};
    bool state=e.saving;
    unsigned taps=2+((bits>>31)&7),issued=0;
    for (unsigned k=0;k<taps;k++) {
        if (seq.pending && (bits & (1ULL<<(k+40)))) state=seq.requested;
        if (bits & (1ULL<<(k+16))) {
            CCPPowerDecision note=CCPPowerAdvance(&seq,state,false);
            issued+=note==CCPPowerIssue;
            assert(CCPPowerAdvance(&seq,state,false)!=CCPPowerIssue);
        }
        CCPPowerDecision tap=CCPPowerAdvance(&seq,state,true);
        if(tap==CCPPowerIssue) {assert(seq.requested!=state);issued++;}
        assert(seq.desired==(bool)(e.saving ^ ((k+1)&1)));
    }
    for (int j=0;j<2 && seq.pending;j++) {
        state=seq.requested;
        issued+=CCPPowerAdvance(&seq,state,false)==CCPPowerIssue;
    }
    assert(!seq.pending && state==(bool)(e.saving ^ (taps&1)));
    assert(issued<=taps && (issued&1)==(taps&1));
    bool system=e.saving,button=(bits>>3)&1,controller=(bits>>4)&1;
    bool safe=(bits>>5)&1,rev=(bits>>6)&1,expanded=(bits>>7)&1;
    CCVVolumeDismiss d={.epoch=n};
    bool hold=CCVHoldVolume(&d,CCVPresented,true,expanded,(bits>>8)&1,p.grant);
    uint64_t epoch=d.epoch;
    stats->fromOn+=system;
    stats->buttonStale+=button!=system;
    stats->controllerStale+=safe && controller!=system;
    stats->held+=hold;stats->returning+=hold && rev;
    CCPPowerRepair r=CCPPowerCompare(true,true,system,safe,controller,button);
    assert(r.button==(button!=system));
    assert(r.controller==(safe && controller!=system));
    if (r.controller) controller=system;
    if (r.button) button=system;
    assert(button==system && (!safe || controller==system));
    // The action reads the repaired control, then the OS accepts or refuses.
    bool desired=!(safe?controller:button);
    assert(desired!=system);
    bool accepted=(bits&63)!=0;
    bool actual=accepted?desired:system;
    bool trait=(bits>>10)&1;
    assert(CCPPowerHighlight(8,actual,trait)==actual);
    assert(CCPPowerHighlight(9,actual,trait)==trait);
    double a=CCVTintSelection(8,true,CCPPowerHighlight(8,actual,trait),expanded);
    assert(a==(actual?(expanded?.22:.34):0.));
    assert(CCVTintSelection(8,false,actual,expanded)==0.);
    uint64_t ticket=n+1,latest=ticket+((bits>>11)&1);
    bool same=(bits>>12)&1,enabled=(bits>>13)&1;
    bool fire=CCPPowerCurrent(ticket,latest,same,enabled);
    assert(fire==(ticket==latest && same && enabled));
    r=CCPPowerCompare(enabled,same,actual,safe,controller,button);
    assert(r.button==(enabled && same && accepted));
    assert(r.controller==(safe && enabled && same && accepted));
    if (hold) {
        unsigned grant=CCVReleaseVolume(&d,rev);
        assert(grant==(rev?p.grant:0));
        assert(!CCVReleasePending(d,epoch,CCVPresented));
    }
    const double rates[]={15.,20.,23.976,24.,25.,29.97,30.,60.};
    double rate=rates[(bits>>27)&7];
    double timestamp=((bits>>31)&0xFFFF)/rate;
    double previous=timestamp-(1.+((bits>>48)&7))/rate;
    bool send=CCVSubmitPTS(timestamp,previous,rate,fps,false);
    if (e.hot || e.reduce) assert(!send);
    if (fps && timestamp-previous>1./fps+1.e-8) assert(send);
    assert(!CCVSubmitPTS(timestamp,timestamp,rate,fps,false));
    double delay=((bits>>16)&127)*.001;
    bool batch=CCVBatchDiscard(true,delay,fps);
    assert(!CCVBatchDiscard(false,delay,fps));
    if (!fps || delay>.051 || e.hot || e.reduce) assert(!batch);
    stats->batch+=batch;
    stats->checks++;
    return ((uint64_t)issued<<44)^((uint64_t)send<<41)^((uint64_t)hold<<40)^((uint64_t)batch<<39)^((uint64_t)actual<<38)^((uint64_t)fire<<37)^r.button;
}
