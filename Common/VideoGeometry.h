#pragma once
#include <math.h>
#include <stdbool.h>

typedef struct { double radius; unsigned corners; } CCVShape;
// Work in the actual local coordinate space of the view. The layer's
// bounds, not the grid cell count, determine the final crop.
static inline bool CCVValidBounds(double w,double h) {
    return isfinite(w) && isfinite(h) && w>=1 && h>=1;
}
static inline CCVShape CCVClipShape(double w,double h,double radius,
                                    unsigned mask,unsigned outer) {
    if (!CCVValidBounds(w,h)) return (CCVShape){0,0};
    double limit=(w<h?w:h)*.5;
    if (!isfinite(radius) || radius<0) radius=0;
    return (CCVShape){radius>limit?limit:radius,mask&outer&15u};
}
static inline bool CCVMatches(double w,double h,double mw,double mh) {
    return CCVValidBounds(w,h) && CCVValidBounds(mw,mh) && fabs(w-mw)<=1 && fabs(h-mh)<=1;
}
// Bound both stale frame catch-up and a corrupt time stamp. Imported movies
// are capped at 30 fps. Preserve the cadence of healthy lower-rate material.
static inline double CCVDeadline(double target,double now,double previous) {
    if (!isfinite(target) || target<now) target=now;
    if (target<previous+1./60.) target=previous+1./60.;
    return target>now+1.?now+1.:target;
}
static inline double CCVProgress(double fraction) {
    return !isfinite(fraction) || fraction<=0?0:fraction>=1?1:fraction;
}
// Keep the global wallpaper first and move the active expanded module
// to second position. Enumerate all remaining slots exactly once.
static inline int CCVSlotAt(int rank,int expanded,int count) {
    if (expanded<=1 || expanded>=count || rank<1 || rank>expanded) return rank;
    return rank==1?expanded:rank-1;
}
// Each repeat should hold the last frame for its encoded duration.
// Fallback covers invalid duration metadata, including one-frame clips.
static inline double CCVFrameHold(double duration,double rate) {
    if (isfinite(duration) && duration>=1./60. && duration<=1.) return duration;
    return isfinite(rate) && rate>=1. && rate<=30.?1./rate:1./30.;
}
static inline bool CCVCanRestore(double current,double applied) {
    return isfinite(current) && isfinite(applied) && fabs(current-applied)<.001;
}
