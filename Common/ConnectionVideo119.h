#pragma once
#include "ConnectionVideo118.h"
#include <stddef.h>

// Source coordinates are in display pixels, not coded pixels. A split
// video may already be cropped to a square or a wide tile at import.
typedef struct { double width,height; } CCVSource119;
static inline bool CCVUsableSource119(CCVSource119 s) {
    return s.width>0 && s.height>0 && isfinite(s.width+s.height);
}
static inline CCVSource119 CCVFlightSource119(CCVSource119 poster,CCVSource119 frame,
                                             CCVSource119 track,bool video) {
    if (video && CCVUsableSource119(frame)) return frame;
    if (video && CCVUsableSource119(track)) return track;
    return CCVUsableSource119(poster)?poster:(CCVSource119){0};
}
// Hold one full-resolution NV12 picture per distinct source when the
// visible plane data fits. Never downsample a frame to make it fit.
static inline bool CCVCanHold119(size_t width,size_t height,size_t bytes) {
    return width && height && width<=1280 && height<=1280 &&
        width*height<=1280u*720u && bytes && bytes<=(2u<<20);
}
// The group is composited over the individual tile. Correct its residual
// contribution when a translucent photo is on top. The two endpoints keep
// the exact gain of the matching resting view, including on reversal.
static inline double CCVFlightGain119(double progress,bool compact,double tile,double group) {
    double mix=CCVConnectionMix118(progress);
    if (!compact) return group*mix;
    if (group>=1) return tile;
    return tile*(1.-mix)/(1.-group*mix);
}
