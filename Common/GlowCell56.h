#pragma once
#include "GlowGeometry.h"
#include "Surface55.h"
#include "GlowFit50.h"

// An initial zero is common in viewWillAppear. It is not a real motion
// sample. The endpoints alone must never light up the previous screen.
static inline bool CCGUpdate56(CCGGate *g,double raw) {
    if (g->stage==CCGOpening && g->alpha<=0 && raw>=.999) return false;
    return CCGUpdate55(g,raw);
}
// A known full-size button can contract in place under a finger. An
// inset glyph, independent transform or off-centre view must not qualify.
static inline bool CCGPressFit56(double w,double h,double localW,double localH,
                                 double left,double top,double width,double height) {
    if (!(localW>=24 && localH>=24 && fabs(localW-w)<=1.1 && fabs(localH-h)<=1.1 &&
          width>0 && height>0 && width<=localW && height<=localH)) return false;
    double sx=width/localW,sy=height/localH;
    return sx>=.50 && sy>=.50 && fabs(sx-sy)<=.003 &&
           fabs(left+(width-w)*.5)<=.26 && fabs(top+(height-h)*.5)<=.26;
}
// Test the original clip, never the previous sample. Subpixel float
// conversion noise must not restart seven animations at a layout boundary.
// A changed mask, phase, slice, screen scale or style is never equivalent.
static inline bool CCGReusable56(CCGShapeID a,CCGShapeID b) {
    if (CCGSameShape(a,b)) return true;
    if (!(a.scale>=1 && a.scale<=8) || a.scale!=b.scale || a.style!=b.style ||
        a.level!=b.level || a.phase!=b.phase || a.continuous!=b.continuous ||
        CCGNeedsSlice(a) || CCGNeedsSlice(b)) return false;
    const double limit=1./(256.*a.scale);
    return fabs(a.width-b.width)<=limit && fabs(a.height-b.height)<=limit &&
           fabs(a.radius-b.radius)<=limit;
}

// Both halves and the four strokes of the tide share the same clock.
// This is geometry data only. It never retains live views or animations.
typedef struct { double crest,foam,alpha,tail[4]; } CCGTideSample56;
static inline CCGTideSample56 CCGTideAt56(double u) {
    double v=1.43*CCGDrift(u);
    double f=fmax(0.,fmin(1.,fmin(u,1.-v)*10.));
    CCGTideSample56 s={fmin(1.,v),f*f*(3.-2.*f),CCGTideFade(u),{0}};
    for(int j=0;j<4;j++) s.tail[j]=fmin(1.,fmax(0.,v-CCGTideTrail(j)));
    return s;
}
