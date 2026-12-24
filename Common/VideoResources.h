#pragma once
#include "VideoPlan.h"
#include <stddef.h>

// One source can supply multiple tiles. Make all retention decisions in
// source space, before removing any entry, including a hidden first owner.
static inline CCVMask CCVNeededSources(const CCVMask *sources,CCVMask visible) {
    CCVMask needed=0;
    for (int i=0;i<CCVCount;i++) if (visible&CCVBit(i)) needed|=sources[i];
    return needed;
}
// When resources are scarce, defer speculative work to real visible hosts.
// The backdrop must be ready for its first reveal and Volume metadata is
// also used to negotiate a service handoff before a local host exists.
static inline bool CCVPreloadSlot(int slot,bool scarce) {
    return !scarce || slot==0 || slot==3;
}
// A long idle period does not need to keep all optional decoded posters.
// Retain the four regular controls and a bounded amount of secondary art.
// Costs come from actual decoded row strides, independently of JPEG size.
static inline CCVMask CCVIdleSources(const CCVMask *sources,const size_t *cost,size_t allowance) {
    CCVMask keep=CCVNeededSources(sources,15u);
    for (int i=4;i<CCVCount;i++) {
        CCVMask bit=CCVBit(i);
        if (sources[i]!=bit || !cost[i] || cost[i]>allowance) continue;
        keep|=bit;
        allowance-=cost[i];
    }
    return keep;
}
// Apply existing slow-start spacing only to additional decoder construction.
// Playback, frame rate, visibility, graphic dimensions and quality are never
// changed by this decision.
static inline CCVEnvironment CCVStartBudget(CCVEnvironment env,bool scarce,unsigned running) {
    // CCVAdmitPlayer uses this hint for the *following* start. Waiting
    // between readers four and five still leaves the first four unchanged.
    if (scarce && running>=3) env.saving=true;
    return env;
}
