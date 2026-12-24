#pragma once
#include <math.h>
#include <stdbool.h>
// One native cell is authoritative. If its metrics are unavailable, keep
// a compact square fallback for older grids and detached connection tiles.
static inline bool CCGSingleCell(double w,double h,double unitW,double unitH) {
    if (!isfinite(w)||!isfinite(h)||w<24||h<24) return false;
    if (isfinite(unitW) && isfinite(unitH) && unitW>=32 && unitH>=32 &&
        unitW<=200 && unitH<=200 && fabs(unitW-unitH)<=8)
        return fabs(w-unitW)<=2. && fabs(h-unitH)<=2.;
    return w<=132 && h<=132 && fabs(w-h)<=1.;
}
// Account for rounding of the outer edge but reject inset icons, displaced
// content, shrink animations and anything extending outside the wrapper.
static inline bool CCGAligned(double w,double h,double x,double y,double width,double height) {
    double r=w-x-width,b=h-y-height;
    return width>=24 && height>=24 && x>=-.01 && y>=-.01 && r>=-.01 && b>=-.01 &&
           x<=.55 && y<=.55 && r<=.55 && b<=.55 && fabs(x-r)<=.51 && fabs(y-b)<=.51;
}
// Numeric identity avoids formatting a string for every unchanged layout.
typedef struct {
    double width,height,clipWidth,clipHeight,top,radius,scale,phase;
    int level,style;
    bool continuous;
} CCGShapeID;
static inline bool CCGSameShape(CCGShapeID a,CCGShapeID b) {
    return a.width==b.width && a.height==b.height && a.clipWidth==b.clipWidth &&
           a.clipHeight==b.clipHeight && a.top==b.top && a.radius==b.radius &&
           a.scale==b.scale && a.phase==b.phase && a.level==b.level &&
           a.style==b.style && a.continuous==b.continuous;
}
static inline bool CCGNeedsSlice(CCGShapeID a) {
    return a.top!=0 || a.width!=a.clipWidth || a.height!=a.clipHeight;
}
