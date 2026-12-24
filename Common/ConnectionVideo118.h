#pragma once
#include "VideoPolicy.h"
#include <math.h>

// Positions are in the animation canvas. The full image always uses a
// uniform scale. At p=0 a shared clip must line up across every cutout.
typedef struct {double x,y,scale;} CCVFit118;
static inline CCVFit118 CCVConnectionFit118(double width,double height,
    double cx,double cy,double w,double h,
    double gx,double gy,double gw,double gh,double p,bool shared) {
    if (!(width>0 && height>0 && w>0 && h>0) || !isfinite(width+height+cx+cy+w+h))
        return (CCVFit118){0};
    double factor=fmax(w/width,h/height);
    if (!shared || !isfinite(gx+gy+gw+gh+p) || gw<=0 || gh<=0)
        return (CCVFit118){cx,cy,factor};
    // Move the crop toward the selected tile while the sheet grows.
    // Include the crop offset so an off-centre tile never exposes an edge.
    double t=1-fmin(1,fmax(0,p));
    double dx=(gx-cx)*t,dy=(gy-cy)*t;
    double fit=fmax((w+2*fabs(dx))/width,(h+2*fabs(dy))/height);
    double from=fmax(gw/width,gh/height);
    return (CCVFit118){cx+dx,cy+dy,fmax(fit,factor+(from-factor)*t)};
}
static inline int CCVConnectionSource118(bool separate,int kind) {
    int part=CCVPart112(kind);
    return part<0?-1:(separate?part:1);
}
static inline double CCVConnectionMix118(double p) {
    if (!isfinite(p)) return 0;
    double x=fmax(0,fmin(1,(p-.12)/.68));
    return x*x*(3-2*x);
}
