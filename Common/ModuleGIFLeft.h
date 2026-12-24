#pragma once
#include "ModuleGIFPolicy.h"

// In a decorated two-column control the icon is centred near x = 28%.
// The two captions and the lower-right badge use distinct regions.
// The cutout belongs to the original artwork, never to the moving GIF.
typedef struct { double x,y,width,height; } CCGIFArea;
static inline bool CCGIFWideButton(int slot,double w,double h) {
    return slot>=CCGIFFlashlight && slot<CCGIFCount && slot!=CCGIFNowPlaying &&
        slot!=CCGIFMusicPlus && slot!=CCGIFFocus && h>=38 && h<=110 &&
        w>=1.60*h && w<=3.05*h;
}
static inline CCGIFArea CCGIFLeftHole(double w,double h) {
    double rw=fmin(.24*w,.55*h),rh=.54*h;
    return (CCGIFArea){.28*w-rw*.5,(h-rh)*.5,rw,rh};
}
static inline CCGIFBox CCGIFLeftAnchor(double w,double h) {
    double d=fmin(.20*w,.43*h);
    return (CCGIFBox){.28*w-d*.5,(h-d)*.5,d};
}
// A small separate glyph can be off-centre. A badge next to the
// second line or an ordinary centred system symbol must never qualify.
static inline bool CCGIFSeparateLeft(double w,double h,CCGIFArea r) {
    double x=r.x+r.width*.5,y=r.y+r.height*.5;
    return isfinite(x+y) && r.width>=.12*h && r.height>=.12*h &&
        r.width<=.34*w && r.height<=.82*h && x>=.085*w && x<=.35*w &&
        y>=.32*h && y<=.68*h && r.x+r.width<=.425*w;
}
static inline bool CCGIFSpansLabel(double w,double h,CCGIFArea r) {
    return r.width>0 && r.height>0 && isfinite(r.x+r.y+r.width+r.height) &&
        r.x<=.295*w && r.x+r.width>=.56*w && r.y<=.5*h && r.y+r.height>=.5*h;
}
// Keep the full GIF visible when an old preset has a 400% scale or a
// large offset. Pixel rounding must never move its right edge onto text.
static inline CCGIFBox CCGIFLeftFit(double w,double h,CCGIFBox a,double scale,
                                    double dx,double dy,double pixels) {
    if (!(w>0 && h>0 && a.side>0) || !isfinite(w+h+a.x+a.y+a.side)) return (CCGIFBox){0};
    double p=CCGIFBound(pixels,1,1,4);
    double left=ceil(.055*w*p),right=floor(.400*w*p);
    double top=ceil(.10*h*p),bottom=floor(.90*h*p);
    double limit=fmin(right-left,bottom-top);
    if (limit<1) return (CCGIFBox){0};
    double d=fmin(limit,fmax(1,round(a.side*CCGIFBound(scale,100,25,400)*p/100.)));
    double x=(a.x+a.side*.5+CCGIFBound(dx,0,-64,64))*p;
    double y=(a.y+a.side*.5+CCGIFBound(dy,0,-64,64))*p;
    return (CCGIFBox){fmax(left,fmin(right-d,round(x-d*.5)))/p,
                      fmax(top,fmin(bottom-d,round(y-d*.5)))/p,d/p};
}
// The lower-right mark may include a leading dot. Its hole always
// stays on the original design, independently of the user's GIF offsets.
static inline CCGIFArea CCGIFRightHole(double w,double h) {
    return (CCGIFArea){.625*w,.520*h,.212*w,.295*h};
}
static inline CCGIFBox CCGIFRightAnchor(double w,double h) {
    double side=fmin(.115*w,.235*h);
    return (CCGIFBox){.733*w-.5*side,.662*h-.5*side,side};
}
static inline bool CCGIFSeparateRight(double w,double h,CCGIFArea r) {
    double x=r.x+r.width*.5,y=r.y+r.height*.5;
    return isfinite(x+y) && r.width>=.018*h && r.height>=.018*h &&
        r.width<=.238*w && r.height<=.36*h && x>=.625*w && x<=.855*w &&
        y>=.53*h && y<=.805*h && r.x>=.60*w && r.y>=.46*h &&
        r.x+r.width<=.935*w && r.y+r.height<=.89*h;
}
static inline CCGIFBox CCGIFRightFit(double w,double h,CCGIFBox a,double scale,
                                     double dx,double dy,double pixels) {
    if (!(w>0 && h>0 && a.side>0) || !isfinite(w+h+a.x+a.y+a.side)) return (CCGIFBox){0};
    double p=CCGIFBound(pixels,1,1,4);
    double left=ceil(.630*w*p),right=floor(.899*w*p);
    double top=ceil(.512*h*p),bottom=floor(.858*h*p);
    double limit=fmin(right-left,bottom-top);
    if (limit<1) return (CCGIFBox){0};
    double d=fmin(limit,fmax(1,round(a.side*CCGIFBound(scale,100,25,400)*p/100.)));
    double x=(a.x+.5*a.side+CCGIFBound(dx,0,-64,64))*p;
    double y=(a.y+.5*a.side+CCGIFBound(dy,0,-64,64))*p;
    return (CCGIFBox){fmax(left,fmin(right-d,round(x-d*.5)))/p,
                      fmax(top,fmin(bottom-d,round(y-d*.5)))/p,d/p};
}
#ifdef __OBJC__
static inline CGRect CCGIFRightFrame(CGSize size,CCGIFBox a,double scale,double x,double y) {
    CCGIFBox b=CCGIFRightFit(size.width,size.height,a,scale,x,y,UIScreen.mainScreen.scale);
    return CGRectMake(b.x,b.y,b.side,b.side);
}
static inline CGRect CCGIFLeftFrame(CGSize size,CGRect a,double scale,double x,double y) {
    CCGIFBox b=CCGIFLeftFit(size.width,size.height,
        (CCGIFBox){CGRectGetMinX(a),CGRectGetMinY(a),a.size.width},scale,x,y,UIScreen.mainScreen.scale);
    return CGRectMake(b.x,b.y,b.side,b.side);
}
#endif
