#pragma once
#include <math.h>
#include <stdbool.h>
// Only shade a real interior gap. A drag/reorder or another page must never
// paint a connecting bar between unrelated controls.
typedef struct {double x,y,w,h;} CCPSeamRect;
static inline CCPSeamRect CCPPixelBridge(CCPSeamRect r,double scale) {
    if (!(scale>=1 && scale<=8) || !(r.h>0)) return r;
    double start=floor(r.y*scale)/scale, end=ceil((r.y+r.h)*scale)/scale;
    r.y=start; r.h=end-start; return r;
}
static inline CCPSeamRect CCPJoinGap(CCPSeamRect a,CCPSeamRect b,double scale) {
    CCPSeamRect empty={0};
    if (!isfinite(a.x+a.y+a.w+a.h+b.x+b.y+b.w+b.h+scale) ||
        scale<1 || scale>8 || a.w<32 || b.w<32 || a.h<20 || b.h<20 ||
        fabs(a.x+a.w*.5-b.x-b.w*.5)>3 || fabs(a.w-b.w)>fmin(a.w,b.w)*.12)
        return empty;
    double start=a.y+a.h,gap=b.y-start;
    if (gap<=0 || gap>fmin(10.,.22*fmin(a.h,b.h))) return empty;
    double left=ceil(fmax(a.x,b.x)*scale)/scale;
    double right=floor(fmin(a.x+a.w,b.x+b.w)*scale)/scale;
    if (right<=left) return empty;
    return (CCPSeamRect){left,start,right-left,gap};
}
