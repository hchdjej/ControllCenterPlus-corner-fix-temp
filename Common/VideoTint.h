#pragma once
#include "VideoPolicy.h"
#include <math.h>

// Only actual movie selections opt in. A poster temporarily standing in
// for a video keeps the same treatment as the first decoded frame.
typedef enum {CCVTintOff,CCVTintConnection,CCVTintLevel,CCVTintToggle} CCVTintKind;
static inline CCVTintKind CCVTintFor(int slot,bool movie) {
    if (!movie || slot<1 || slot>=CCVCount) return CCVTintOff;
    if (slot==1) return CCVTintConnection;
    if (slot<=3) return CCVTintLevel;
    return CCVTintToggle;
}
static inline double CCVTintOpacity(bool expanded) {
    return expanded?.22:.34;
}
static inline double CCVTintSelection(int slot,bool movie,bool selected,bool expanded) {
    CCVTintKind type=CCVTintFor(slot,movie);
    // Connectivity already draws its own selected state. Keep the movie
    // classification for the backing layer without whitening the controls.
    return selected && type==CCVTintToggle?CCVTintOpacity(expanded):0;
}
static inline double CCVTintDim(double original,double cap) {
    return isfinite(original) && original>=0 && original<=1 ? fmin(original,cap):cap;
}
static inline double CCVTintWide(bool attached,bool movie,bool expanded) {
    // The horizontal fill already contains 82% white.
    return !attached?1.:movie?CCVTintOpacity(expanded)/.82:.56;
}
