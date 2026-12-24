#pragma once
#include "StackPlacement.h"

// Return an empty drawing area when expanding, unsupported or unavailable.
// Only the visual highlight changes. The button keeps its entire hit region.
static inline CCRect CCPInsetHighlight(double w,double h,double scale) {
    if (!isfinite(w) || !isfinite(h) || !isfinite(scale) || scale<1 || scale>8 ||
        h<40 || w<h*1.15 || h>200 || w>512) return (CCRect){0};
    double margin=round(fmin(6.,fmax(3.,h*.06))*scale)/scale;
    double sides=round(fmin(7.,fmax(margin,w*.033))*scale)/scale;
    return (CCRect){sides,margin,w-2*sides,h-2*margin};
}
static inline bool CCPShowSurface(bool enabled,bool active,unsigned joined,unsigned actual,bool expanded) {
    return enabled && active && joined==7 && actual==7 && !expanded;
}
// During a row edit keep the corners of surviving controls until the next
// valid layout, even when iOS reuses their views without laying out children.
static inline bool CCPKeepRow(bool enabled,int nextRow) {
    return enabled && nextRow>=0 && nextRow<3;
}
static inline CCSize CCPCompactSize(CCSize size,CCModuleKind kind) {
    // Reuse the same compact variant the 2x1 page already offers. Limit
    // this to known module types, never arbitrary multi-row widgets.
    if (kind==CCModuleWide && size.width>0 && size.width<=2 && size.height==2)
        return (CCSize){2,1};
    if (CCIsLevelModule(kind) && size.width==1 && size.height==2) return (CCSize){2,1};
    return size;
}

// A child reused after a row change may not ask for a new frame. Validate
// its position and dimensions before associating it with a new group.
static inline bool CCPReusableRow(CCRect area,CCRect actual,int row,double scale) {
    if (area.width<88 || area.height<132 || area.width>2048 || area.height>2048 ||
        !isfinite(area.x) || !isfinite(area.y)) return false;
    CCRect dst=CCPStackFrame(area.width,area.height,row,scale);
    return dst.width>0 && fabs(actual.x-area.x)<=1.0 && fabs(actual.y-area.y-dst.y)<=1.0 &&
        fabs(actual.width-dst.width)<=1.0 && fabs(actual.height-dst.height)<=1.0;
}
