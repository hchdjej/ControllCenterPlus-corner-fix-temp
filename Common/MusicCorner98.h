#pragma once
#include "MusicCompact97.h"

// Centre the decoration in the upper right of the music header. The old
// fitting pass already accounts for typography, knobs, artwork and bars.
// Slide only towards the free space and preserve a readable text viewport.
static inline CCPMCornerRect CCPMCornerFit98(CCPMusicFrames *f,CCPMSpectrumSpace space,
        CCPMCornerRect r,double w,double h) {
    if (!(r.side>0) || !isfinite(w+h+r.side+r.x+r.y)) return r;
    bool tall=CCPMusicPortrait(w,h);
    double line=ceil(1.22*f->font)+1.5;
    double left=f->coverX+f->side*.5+3;
    double bottom=space.top-1;
    if (tall) bottom=fmin(bottom,f->labelY-line-2);
    else left=fmax(left,f->labelX+fmin(f->labelWidth,w<215?32:60)+4);
    // Provisional frames that only fit beside/below one element keep the
    // original solution. Neither the cover nor the seek target is moved.
    if (left>r.x || bottom<r.y+r.side) return r;
    double right=w<215?w*.255:fmax(w*.16,h*.24);
    double centerY=tall?fmin(46.,h*.165):h*(w<215?.235:.258);
    r.x=CCPMLimit(w-right-r.side*.5,left,r.x);
    r.y=CCPMLimit(centerY-r.side*.5,r.y,bottom-r.side);
    if (!tall) f->labelWidth=fmin(f->labelWidth,r.x-f->labelX-4);
    return r;
}

// The overlay may arrive before the panel's appearance callbacks. A local
// GIF inherits the module's visibility; the manual one needs a live host.
static inline bool CCPMStageCorner98(bool local,bool opening,bool shown,bool member,
                                      bool parked,bool visible) {
    return shown && member && (opening || (!parked && !visible && local));
}
