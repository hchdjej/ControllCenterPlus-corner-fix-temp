#pragma once
#include "VideoGeometry.h"
#include "VideoPolicy.h"

// Focus controls are full-width capsules. Their names can be entirely
// user-supplied. Never identify them by localized titles or ordinal index.
static inline bool CCVActivityFits(double width,double height,double viewport,bool activity,bool control,bool add) {
    if (add || !CCVValidBounds(width,height) || !isfinite(viewport) || viewport<140) return false;
    if (height<32 || height>158 || width>viewport+2 || width<height*1.8) return false;
    return activity ? width>=fmin(220.,viewport*.60) :
           (control && width>=fmin(280.,viewport*.68) && height>=42);
}
static inline double CCVPill(double width,double height,double radius) {
    const double half=fmin(width,height)*.5;
    return radius>0 && isfinite(radius)?fmin(half,radius):half;
}
// Only the auxiliary volume service uses this three-state grant. A still
// does not open a track. The owner budgets the decoder before granting it.
enum {CCVRemoteOff,CCVRemotePoster,CCVRemoteMovie};
static inline unsigned CCVGrant(bool presented,bool selected,bool eligible,bool ready,unsigned used,unsigned limit) {
    if (!presented || !selected || !eligible) return CCVRemoteOff;
    return ready && used<limit?CCVRemoteMovie:CCVRemotePoster;
}
// A stepper is not a second audio route. A multi-output sheet must not
// reuse the level or the mask of a different audio route.
static inline bool CCVSingleVolume(bool volume,bool secondaryVisible) {
    return !volume || !secondaryVisible;
}
// A separately hosted volume track must occupy the visible system tile.
// Compare rectangles in the same screen coordinate space, never by class alone.
static inline bool CCVDetachedTrack(double dx,double dy,double w,double h,double tileW,double tileH) {
    if (!CCVValidBounds(w,h) || !CCVValidBounds(tileW,tileH) || !isfinite(dx) || !isfinite(dy)) return false;
    return fabs(dx)<=fmax(8.,tileW*.14) && fabs(dy)<=fmax(8.,tileH*.14) &&
        w>=tileW*.6 && h>=tileH*.6 && w<=tileW+5 && h<=tileH+5;
}
// Give the expanded module first choice after the wallpaper. In the
// compact panel reserve that position for the volume track if present.
static inline int CCVPriority(int expanded,bool volume) {
    return expanded>0 && expanded<CCVCount ? expanded : volume?3:0;
}
// Only follow a unanimous fade. Never fade the full wallpaper because
// one tile changed state or moved to an expanded sheet.
static inline double CCVPanelOpacity(double first,double second,bool expanded) {
    if (expanded || !isfinite(first) || !isfinite(second)) return 1.;
    double v=fmax(first,second);
    return v>=.96?1.:CCVProgress(v/.96);
}
typedef struct { double scale,dx,dy; } CCVArtworkFit;
// Fit the glyph and both theme labels as one composition, with a small
// safety inset for glyph outlines. No scaling up of a small native glyph.
static inline CCVArtworkFit CCVFitArtwork(double x,double y,double w,double h,
                                         double left,double top,double width,double height) {
    CCVArtworkFit identity={1,0,0};
    if (!CCVValidBounds(w,h) || !CCVValidBounds(width,height) ||
        !isfinite(x) || !isfinite(y) || !isfinite(left) || !isfinite(top) ||
        width<10 || height<10 || w>2048 || h>2048) return identity;
    double scale=fmin(1.,fmin((width-4)/w,(height-4)/h));
    return (CCVArtworkFit){scale,left+width*.5-(x+w*.5)*scale,top+height*.5-(y+h*.5)*scale};
}
// The independent native transition already contributes to the result.
// Apply only the missing fade rather than multiplying two identical ramps.
static inline double CCVBackdropGain(double desired,double inherited) {
    double alpha=CCVProgress(inherited);
    return alpha>.001?CCVProgress(desired/alpha):1.;
}

// The bounds of the package view describe a stock glyph, not the available
// space in the recognition header. Locate that space in *sheet points*.
// Leave symmetric room for the spinner. Large accessibility titles win.
typedef struct { double x,y,w,h; } CCVHeaderRect;
static inline CCVHeaderRect CCVRecognitionSpace(double width,double height,double titleTop,double glyphBottom) {
    if (!CCVValidBounds(width,height) || width<185 || height<145) return (CCVHeaderRect){0};
    double end=isfinite(titleTop) && titleTop>0 ? titleTop :
        (isfinite(glyphBottom)?fmin(59.,glyphBottom+1.):0.);
    double bottom=fmin(fmin(69.,height*.4),end-4.);
    if (bottom<18.) return (CCVHeaderRect){0};
    double h=fmin(52.,bottom-6.),w=fmin(164.,width*.48);
    return (CCVHeaderRect){(width-w)*.5,bottom-h,w,h};
}
// Scale in either direction. A 32-point square may itself already be
// scaled by the system. The limit is the measured title gap in sheet space,
// not the scale of the original package. Inset in sheet space before use.
static inline CCVArtworkFit CCVFitHeader(double x,double y,double w,double h,
                                        double left,double top,double width,double height) {
    if (!CCVValidBounds(w,h) || !CCVValidBounds(width,height) || !isfinite(x) || !isfinite(y) ||
        !isfinite(left) || !isfinite(top) || w>2048. || h>2048.) return (CCVArtworkFit){1,0,0};
    double s=fmin(12.,fmin(width/w,height/h));
    return (CCVArtworkFit){s,left+width*.5-(x+w*.5)*s,top+height*.5-(y+h*.5)*s};
}
// Only for a system clip that would again reduce a wide theme to a
// small square. Ordinary and lightly clipped headers stay fully live.
static inline bool CCVNeedsHeaderCopy(double w,double h,double wantedW,double wantedH) {
    return CCVValidBounds(wantedW,wantedH) &&
        (!CCVValidBounds(w,h) || w<wantedW*.70 || h<wantedH*.70);
}
