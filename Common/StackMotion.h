#pragma once
#include "StackSurface.h"

// The row's own coordinate space stays valid during an interactive pull.
// Use the exact pixel boundaries computed by the native grid, including
// the two different heights when an odd number of pixels is divided by 3.
typedef struct {
    double offset, anchor, radius;
    unsigned corners;
    bool valid;
} CCPRowMotion;

static inline CCPRowMotion CCPPlanMotion(double width,double height,double scale,int row,
                                         double w,double h,double radius) {
    if (!isfinite(width) || !isfinite(height) || !isfinite(scale) ||
        !isfinite(w) || !isfinite(h) || !isfinite(radius) || scale<1 || scale>8 ||
        row<0 || row>=3 || width<88 || width>2048 || height<132 || height>2048 ||
        w<80 || h<40 || fabs(width-w)>1./scale+.01) return (CCPRowMotion){0};
    CCRect part=CCPStackFrame(width,height,row,scale);
    if (fabs(part.height-h)>1./scale+.01) return (CCPRowMotion){0};
    double shift=height*.5-part.y-h*.5;
    return (CCPRowMotion){shift,.5+shift/h,fmin(fmax(0.,radius),fmin(w,h)*.5),
                          CCPGroupCornerBits(row),true};
}

static inline bool CCPTracksRow(double w,double h,double hostW,double hostH) {
    return w>=80 && h>=40 && w<=2048 && h<=2048 &&
           fabs(w-hostW)<=.501 && fabs(h-hostH)<=.501;
}

// Only a full-size, centered animation wrapper with the native default
// anchor can opt in. A foreign anchor or a non-identity transform is a veto.
static inline bool CCPMaySharePivot(bool identity,double x,double y,double dx,double dy) {
    return identity && x==.5 && y==.5 && fabs(dx)<.01 && fabs(dy)<.01;
}
static inline bool CCPHasAllPivots(unsigned mask) { return mask==7; }
static inline bool CCPSystemRecentered(double distance,double shift) {
    return fabs(shift)>.01 && fabs(distance)<.01;
}
