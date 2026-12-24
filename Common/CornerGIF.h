#pragma once
#include "MusicMisc.h"

// This header belongs only to the decorative GIF. Button files keep their
// original signature, pixel limits and timing.
enum {
    CCPMStillMagic94=0x53493439, CCPMCornerMagic=0x31474943, CCPMCornerPixels=6291456, CCPMCornerEdge=900, CCPMCornerSmall=150,
    CCPMCornerBytes=sizeof(CCPMArtHeader)+4*CCPMArtFrameLimit+4*CCPMCornerPixels
};
// At 50 pt on a 3x screen, 150 px is already native resolution.
static inline bool CCPMPreferSmall(double points) {return points>0 && points*3<=CCPMCornerSmall;}
static inline size_t CCPMCornerLength(CCPMArtHeader h) {
    if (h.magic==CCPMStillMagic94 && h.count==1 && h.side>0 && h.side<=CCPMCornerEdge)
        return sizeof(h)+4+4*h.side*h.side;
    if (h.magic!=CCPMCornerMagic || h.count<2 || h.count>CCPMArtFrameLimit ||
        !h.side || h.side>CCPMCornerEdge || h.side*h.side*h.count>CCPMCornerPixels) return 0;
    return sizeof(h)+4*h.count*(1+h.side*h.side);
}
typedef struct {
    CCPMArtHeader header;
    uint32_t first[CCPMArtFrameLimit], delay[CCPMArtFrameLimit];
} CCPMCornerPlan;
// Merge adjacent short delays first. A later reduction samples groups of
// frames and carries every omitted delay into the selected keyframe.
static inline bool CCPMPlanCorner(const uint32_t *ms,unsigned n,unsigned sourceEdge,CCPMCornerPlan *out) {
    if (!out || !ms || n<2 || n>CCPMArtSourceLimit || !sourceEdge) return false;
    *out=(CCPMCornerPlan){0};
    unsigned first[CCPMArtSourceLimit],groups=0;
    uint32_t covered=0,deadline=0;
    for (unsigned i=0;i<n;i++) {
        if (!ms[i] || ms[i]>60000) return false;
        if (!i || covered>=deadline) {
            first[groups++]=i;
            deadline=(covered/40+1)*40;
        }
        covered+=ms[i];
    }
    if (groups==1) first[groups++]=n-1;
    unsigned cnt=groups>CCPMArtFrameLimit?CCPMArtFrameLimit:groups;
    unsigned side=(unsigned)sqrt(CCPMCornerPixels/cnt);
    if (side>CCPMCornerEdge) side=CCPMCornerEdge;
    if (side>sourceEdge) side=sourceEdge;
    out->header=(CCPMArtHeader){CCPMCornerMagic,side,cnt};
    for (unsigned k=0;k<cnt;k++) {
        unsigned a=first[k*groups/cnt],b=(k+1==cnt)?n:first[(k+1)*groups/cnt];
        out->first[k]=a;
        for (unsigned j=a;j<b;j++) out->delay[k]+=ms[j];
        if (!out->delay[k] || out->delay[k]>1200000) return false;
    }
    return CCPMCornerLength(out->header)>0;
}
typedef struct { double x,y,side; } CCPMCornerRect;
static inline double CCPMCornerBound(double v,double low,double high) {
    return fmin(high,fmax(low,v));
}
// Offsets are in points relative to an 8 pt top-right inset. For oversized
// sprites the panel clips to its bounds and the excess can be panned.
static inline double CCPMCornerAxis(double span,double side,double p) {
    double d=span-side;
    return CCPMCornerBound(p,fmin(0,d),fmax(0,d));
}
static inline CCPMCornerRect CCPMCornerFrame(double w,double h,double side,double x,double y) {
    if (!isfinite(w)||!isfinite(h)||w<1||h<1) return (CCPMCornerRect){0};
    side=isfinite(side)?round(CCPMCornerBound(side,1,300)):50;
    x=isfinite(x)?round(CCPMCornerBound(x,-400,400)):0;
    y=isfinite(y)?round(CCPMCornerBound(y,-400,400)):0;
    double left=w>=side?w-side-8:(w-side)*.5;
    double top=h>=side?8:(h-side)*.5;
    return (CCPMCornerRect){CCPMCornerAxis(w,side,left+x),CCPMCornerAxis(h,side,top+y),side};
}
static inline unsigned CCPMCornerPace(bool reduce,bool captured,bool low,bool hot) {
    return reduce?0:hot?8:(captured||low)?12:25;
}
// A short final partial time bin must not push the average rate above
// the budget when the loop repeats. Very short clips use two keys and
// a minimum playback duration of two intervals.
static inline unsigned CCPMCornerKeys(const double *keys,unsigned count,double duration,
                                      unsigned rate,unsigned *indices) {
    if (!rate || !indices || !keys || count<2 || count>CCPMArtFrameLimit ||
        !(duration>0) || !isfinite(duration)) return 0;
    double bins=fmin(CCPMArtFrameLimit,fmax(2,floor(duration*rate+1.e-7)));
    unsigned n=0;
    double next=0;
    for (unsigned i=0;i<count;i++) {
        double tick=keys[i]*duration*rate;
        if (tick+1.e-7<next) continue;
        indices[n++]=i;
        next=floor(tick+1.e-7)+1;
    }
    if (n==1) indices[n++]=count-1;
    if (n>bins) {
        unsigned limit=(unsigned)bins;
        for (unsigned i=1;i<limit;i++) indices[i]=indices[(i*n)/limit];
        n=limit;
    }
    return n;
}
// Sample against elapsed time instead of counting callbacks. Keep two
// distinct slots even for a tiny two-frame GIF on a busy recording device.
static inline unsigned CCPMCaptureFrame96(const double *keys,unsigned n,double duration,
                                           unsigned rate,double elapsed) {
    if (!keys || n<2 || !rate || !(duration>0) || !isfinite(duration) ||
        !(elapsed>0) || !isfinite(elapsed)) return 0;
    double period=fmax(duration,2./rate);
    double phase=fmod(elapsed,period)/period;
    if (duration*rate<2) return phase<.5?0:n-1;
    unsigned lo=0,hi=n;
    while (lo+1<hi) {
        unsigned mid=(lo+hi)/2;
        if (keys[mid]<=phase) lo=mid;
        else hi=mid;
    }
    return lo;
}

static inline bool CCPMCornerVisible(bool token,bool presented,bool hidden,bool idleEmpty,
                                      double width,double height) {
    return token && presented && !hidden && !idleEmpty && isfinite(width) &&
        isfinite(height) && width>=1 && height>=1;
}

static inline bool CCPMCornerCanMount95(bool presented,bool parked,bool suppressed,bool closing,
                                         bool hidden,bool inHost) {
    return presented && !parked && !suppressed && !closing && !hidden && inHost;
}

static inline CCPMCornerRect CCPMAnchor96(CCPMCornerRect r,double w,double h,double right,double top) {
    if (isfinite(right) && isfinite(top)) {
        r.x=CCPMCornerAxis(w,r.side,right-r.side);
        r.y=CCPMCornerAxis(h,r.side,top);
    }
    return r;
}

static inline CCPMCornerRect CCPMScreen95(double w,double h,double side,double x,double y){
    if (!(w>0 && h>0) || !isfinite(w+h+side+x+y)) return (CCPMCornerRect){0};
    double edge=fmin(fmin(w,h),CCPMCornerBound(side,1,300));
    return (CCPMCornerRect){(w-edge)*(CCPMCornerBound(x,0,150)/150.),
                           (h-edge)*(CCPMCornerBound(y,0,100)/100.),edge};
}
