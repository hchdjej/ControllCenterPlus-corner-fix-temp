#pragma once
#include "ModuleGIFStorage.h"

enum { CCGIFVolume=6, CCGIFBrightness=7, CCGIFFlashlight=8, CCGIFQR=9, CCGIFFocus=12, CCGIFRecord=16, CCGIFNowPlaying=18, CCGIFMusicPlus=19, CCGIFQuickNote=27, CCGIFHome=29, CCGIFKnown=51, CCGIFCount=64 };
typedef uint64_t CCGIFMask;
static inline CCGIFMask CCGIFBit(int i) {
    return (unsigned)i<CCGIFCount ? UINT64_C(1)<<i : 0;
}
// Only controls with an observable on/off state offer state-specific GIFs.
static inline bool CCGIFStateful(int slot) {
    switch (slot) {
        case 0:case 1:case 2:case 3:case 4:case 5: // connectivity
        case CCGIFFlashlight:case 10:case 11:case CCGIFFocus:
        case 13:case 14:case 15:case CCGIFRecord:case 17:
        case 20:case 22:case 31:case 36:case 37:case 38:case 39:
        case 41:case 42:case 44:case 47:case 48:return true;
        default:return false;
    }
}
static inline int CCGIFMode(int slot,bool active,bool hasOn,bool hasOff) {
    if (!CCGIFStateful(slot)) return 0;
    return active?(hasOn?1:0):(hasOff?2:0);
}
// Slots retain their original IDs. A second, independent namespace is
// used for the lower-right artwork in the 2×1 layout catalog.
enum { CCGIFRightDefault=3, CCGIFRightOn=4, CCGIFRightOff=5 };
static inline bool CCGIFHasRight(int i) {
    return i==8 || i==10 || i==11 || (i>=13 && i<=17) ||
           (i>=20 && i<=36) || i==41 || i==49 || i==50;
}
static inline bool CCGIFValidMode(int i,int mode) {
    return (unsigned)i<CCGIFCount && (unsigned)mode<=CCGIFRightOff &&
           (mode<CCGIFRightDefault || CCGIFHasRight(i)) &&
           (mode%3==0 || CCGIFStateful(i));
}
static inline int CCGIFRightMode(int i,bool active,bool on,bool off) {
    return CCGIFRightDefault+CCGIFMode(i,active,on,off);
}
typedef struct { double x,y,side; } CCGIFBox;
static inline int CCGIFGroup(int slot) {
    return slot<0 || slot>=CCGIFCount ? -1 : slot;
}
static inline double CCGIFBound(double x,double def,double low,double high) {
    return isfinite(x)?fmax(low,fmin(high,x)):def;
}
// One coordinate system in points, even when the editor magnifies the preview.
static inline CCGIFBox CCGIFPlace(double w,double h,double cx,double cy,double base,
                                 double scale,double dx,double dy) {
    if (!(w>0 && h>0 && base>0) || !isfinite(w+h+cx+cy+base)) return (CCGIFBox){0};
    double side=base*CCGIFBound(scale,100,25,400)/100.;
    double keep=fmin(side*.5,fmin(w,h)*.25);
    double x=CCGIFBound(cx+CCGIFBound(dx,0,-64,64),w/2,keep,w-keep);
    double y=CCGIFBound(cy+CCGIFBound(dy,0,-64,64),h/2,keep,h-keep);
    return (CCGIFBox){x-side/2,y-side/2,side};
}

// Avoid a rounded clipping pass when all four corners are safely inside
// the control. Leave room for interpolation even on a 1x surface.
static inline bool CCGIFNeedsClip(double w,double h,double radius,double x,double y,double side) {
    if (!isfinite(w+h+radius+x+y+side) || !(side>0 && w>0 && h>0)) return true;
    double mx=fmin(x,w-x-side)-1.,my=fmin(y,h-y-side)-1.;
    if (mx<0 || my<0) return true;
    double r=fmin(fmax(0,radius),.5*fmin(w,h));
    double dx=fmax(0,r-mx),dy=fmax(0,r-my);
    return dx*dx+dy*dy>r*r;
}
