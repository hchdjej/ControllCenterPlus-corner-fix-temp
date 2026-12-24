#pragma once
#include "CornerGIF.h"

// The 98 header solver reserves a safe rectangle for the title and controls.
// Its centre is the anchor, not an upper bound on the user's image size.
// Keep the top-right convention for callers passing a larger guide rectangle.
static inline CCPMCornerRect CCPMCornerDraw99(double requested, double right, double top,
                                              double guideWidth, double guideHeight) {
    if (!isfinite(requested) || !isfinite(right+top+guideWidth+guideHeight) ||
        requested<=0 || guideWidth<=0 || guideHeight<=0) return (CCPMCornerRect){0};
    double side=CCPMCornerBound(requested,1,300);
    double guide=fmin(side,fmin(guideWidth,guideHeight));
    double extra=(side-guide)*.5;
    return (CCPMCornerRect){right-guide-extra,top-extra,side};
}
