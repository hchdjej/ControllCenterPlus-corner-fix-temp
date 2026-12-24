#pragma once
#include "VideoMotion.h"

// Each source is represented by one bit. The identity is private to one
// plan. Several slots can refer to the same movie, even after a switch edit.
typedef struct {
    CCVMask sources[CCVCount];
    CCVMask ready,movie,compact,running;
    bool service,wantsMovie,settled;
    int expanded;
} CCVRequest;
typedef struct {
    CCVMask live,leaders,keys,fullKeys,sourceLimit;
    unsigned grant,full,total;
} CCVPlan;
static inline CCVMask CCVBit(int i) {
    return (unsigned)i<CCVCount?(UINT64_C(1)<<i):0;
}
static inline unsigned CCVFirst(CCVMask bits) {
    return bits?(unsigned)__builtin_ctzll(bits):CCVCount;
}
// The primary four may use their original movie before Settings has made
// lightweight versions. Extra video readers require small, validated assets
// or an unused original-reader slot. Existing owners win ties.
static inline CCVPlan CCVAllocate(CCVEnvironment e, const CCVRequest *r) {
    CCVPlan p={0};
    unsigned limit=CCVLimit(e);
    p.grant=CCVGrant(e.presented && r->settled,r->service,r->service,r->wantsMovie,0,limit);
    if (!limit) return p;
    if (p.grant==CCVRemoteMovie) {p.full=1;p.total=1;}
    CCVMask pending=r->movie & r->ready;
    if (r->service) pending&=~CCVBit(3);
    const CCVMask priority=15u | CCVBit(r->expanded);
    while (pending) {
        CCVMask top=pending & 15u;
        if (!top) top=pending & priority;
        // Reserve visible, compact connection feeds after the primary
        // controls and expanded module, still within the same reader limit.
        if (!top) top=pending & r->compact & (UINT64_C(63)<<CCVSplit112);
        if (!top) top=pending & r->running;
        unsigned i=CCVFirst(top?top:pending);
        CCVMask bit=CCVBit(i),source=r->sources[i];
        pending&=~bit;
        if (!source) continue;
        bool compact=(r->compact & bit)!=0;
        CCVAction a=CCVDecide(e,i,true,true,true,true,(p.keys & source)!=0,compact?0:p.full);
        // Keep the 111 maximum of fifteen concurrent movie readers.
        // Additional views of a live source can still share it.
        if (p.total>=15 && a!=CCVShare) {
            p.sourceLimit|=bit;
            continue;
        }
        if (a==CCVStill || a==CCVHide) continue;
        p.live|=bit;
        if (a==CCVShare) continue;
        p.leaders|=bit;p.keys|=source;p.total++;
        if (!compact) {p.full++;p.fullKeys|=source;}
    }
    return p;
}
// Editing Volume and starting capture do not change the eligibility of
// other sources. Instead lower the output cadence of small busy surfaces.
// The stream clock remains tied to the source PTS, so clips never slow down.
static inline unsigned CCVOutputRate(CCVEnvironment e,bool panel,bool focus,unsigned count) {
    if (!CCVLimit(e)) return 0;
    if (panel) return e.saving?20:30;
    if (e.saving) return focus?18:12;
    if (focus) return e.recording?20:30;
    if (count>=8) return e.recording?12:15;
    if (e.recording || count>=4) return 20;
    return 30;
}
// Preserve the regular four-slot cadence on the main controls even
// when many optional tiles are playing compact copies.
static inline unsigned CCVDeliveryRate(CCVEnvironment e,int slot,bool focus,unsigned count) {
    return CCVOutputRate(e,slot==0,focus,(unsigned)slot<4 && count>4?4:count);
}
static inline bool CCVSubmitPTS(double pts,double last,double rate,unsigned ceiling,bool first) {
    if (!ceiling) return false;
    if (first || !isfinite(pts) || !isfinite(last) || pts<last) return true;
    // The nearest integer stride can exceed the budget (29.97 -> 12
    // used to yield 14.985) or lose too many frames (20 -> 18 gave 10).
    // Use one source frame per output interval. A half-sample bias picks
    // the nearest frame for fractional ratios and tolerates PTS rounding.
    // Empty intervals are not replayed after a stall or a rate change.
    if (pts==last) return false;
    double bias=isfinite(rate) && rate>0 ? .5*fmin(1.,ceiling/rate) : 0.;
    return floor(pts*ceiling+bias+1.e-7)>floor(last*ceiling+bias+1.e-7);
}
// Keep the admission clock continuous across a decoder reopen. A reset of
// the raw PTS is not a new stream. Decode deadlines still follow the asset.
typedef struct { double offset,last; bool started; } CCVLoopClock114;
static inline bool CCVSubmitLoop114(CCVLoopClock114 *clock,double pts,double previous,
                                    double hold,double rate,unsigned target,bool first) {
    if (!target || !isfinite(pts)) return false;
    if (first && clock->started) clock->offset+=previous+hold-pts;
    double time=clock->offset+pts;
    if (!CCVSubmitPTS(time,clock->last,rate,target,!clock->started)) return false;
    clock->started=true;
    clock->last=time;
    return true;
}
enum { CCVTileLong=960, CCVTileShort=540 };
// Aspect-fill can crop away most of the long axis on a vertical slider.
// Avoid pre-enlarging small clips. Keep sample dimensions even for 4:2:0.
typedef struct { unsigned width,height; } CCVTilePixels;
static inline CCVTilePixels CCVTileDimensions(double w,double h,bool spacious) {
    if (!isfinite(w) || !isfinite(h) || w<2 || h<2) return (CCVTilePixels){0};
    double scale=fmin(1.,fmin((spacious?CCVTileLong:768.)/fmax(w,h),
                                (spacious?CCVTileShort:432.)/fmin(w,h)));
    return (CCVTilePixels){(unsigned)fmax(2.,floor(w*scale/2)*2),
                           (unsigned)fmax(2.,floor(h*scale/2)*2)};
}
// The expanded connectivity panel in iOS 16 is much larger than a tile.
// One shared source still counts as one reader in the normal playback plan.
static inline bool CCVConnectionOriginal(bool connected,bool remote,bool saving,bool hot) {
    return connected && !remote && !saving && !hot;
}
static inline bool CCVCompactTrack(double w,double h,double fps) {
    return isfinite(w) && isfinite(h) && isfinite(fps) && w>=2 && h>=2 &&
        fmax(w,h)<=CCVTileLong && fmin(w,h)<=CCVTileShort && fps>=1 && fps<=20.1;
}
// Do not restart a reader from a delayed check for an old gesture.
static inline bool CCVReaderSilent(CCVTransition flow,uint64_t ticket,bool paused,
                                   unsigned before,unsigned after,bool active) {
    return active && !paused && flow.phase==CCVPresented && flow.generation==ticket && before==after;
}
static inline bool CCVCompleteCopy(double source,double tile) {
    return isfinite(source) && isfinite(tile) && source>0 && tile>0 &&
           fabs(source-tile)<=.10 && tile>=source*.95;
}
static inline bool CCVRetryLayer(bool failed,bool requiresFlush,double blockedFor,double sinceReset) {
    return sinceReset>=.5 && (failed || requiresFlush || blockedFor>=.32);
}
static inline bool CCVKeepReader(bool sameAsset,bool requested,bool active) {
    return sameAsset && requested && active;
}
// After discarding a non-displayed frame it is safe to fetch at most
// one more sample in the same worker turn. No early display or spin.
static inline bool CCVBatchDiscard(bool firstDiscard,double wait,unsigned ceiling) {
    return firstDiscard && ceiling>0 && wait>=0. && wait<=.051;
}
