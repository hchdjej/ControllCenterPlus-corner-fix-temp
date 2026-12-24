#pragma once
#include "VideoResources.h"

// The six bits correspond to connection identities, never grid positions.
static inline CCVMask CCVSplitMask113(void) {
    return UINT64_C(63)<<CCVSplit112;
}
static inline bool CCVVisible114(int slot,unsigned hidden) {
    return !CCVIsSplit112(slot) || !(hidden & (1u<<(slot-CCVSplit112)));
}
static inline CCVTilePixels CCVSplitPixels113(double w,double h,unsigned columns) {
    if (!isfinite(w) || !isfinite(h) || w<2 || h<2 || (columns!=1 && columns!=2))
        return (CCVTilePixels){0};
    // Crop the same center that aspect-fill would discard. Keep the short
    // edge at or below 256, even, and never enlarge a small source.
    unsigned side=(unsigned)(floor(fmin(256.,fmin(w/columns,h))/2.)*2.);
    return (CCVTilePixels){side*columns,side};
}
// Opening: admit only validated, light split clips. Space starts across
// turns on the same deadline as regular readers. No work survives closing.
static inline CCVStartDecision CCVSplitStart113(CCVTransition *s,CCVEnvironment e,
        uint64_t now,unsigned running,unsigned admitted,bool scarce) {
    if (!CCVCanLayout(*s) || !CCVLimit(e) || running>=admitted || running>=15) return CCVDefer;
    if (now>=s->nextStartNS) {
        s->nextStartNS=now+((scarce || e.recording || e.saving)?16666667u:8333334u);
        return CCVStart;
    }
    if (s->wakePending) return CCVDefer;
    s->wakePending=true;
    return CCVSchedule;
}
static inline bool CCVSplitWake113(CCVTransition *s,uint64_t ticket) {
    if (!CCVCurrentWork(*s,ticket) || !s->wakePending) return false;
    s->wakePending=false;
    return true;
}
static inline unsigned CCVSplitRate113(CCVEnvironment env,unsigned count,bool scarce) {
    unsigned fps=CCVDeliveryRate(env,CCVSplit112,false,count);
    unsigned ceiling=env.saving?12:(scarce || count>=8)?(env.recording?12:15):20;
    return fps<ceiling?fps:ceiling;
}
static inline CCVMask CCVExitMask113(CCVMask sinks,CCVMask visible,bool wallpaper) {
    return sinks&((visible&CCVSplitMask113())|(wallpaper?CCVBit(0):0));
}
