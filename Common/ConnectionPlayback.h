#pragma once
#include "ConnectionMotion.h"

// An implicit CA start is resolved when the transaction reaches the render
// server. Only a correction to an existing flight inherits an absolute time.
typedef struct { double submitted,epoch,duration; } CCPPlayback;
static inline double CCPPlaybackBegin(CCPPlayback clock) {
    return clock.epoch>0 ? clock.epoch : 0;
}
static inline void CCPMarkSubmitted(CCPPlayback *clock,double now) {
    if (!clock->submitted) clock->submitted=now;
}
static inline void CCPResolveEpoch(CCPPlayback *clock,double animationTime,double displayed,double now) {
    if (clock->epoch>0 || !(clock->submitted>0)) return;
    // Some OS versions leave the implicit beginTime at zero on the copy
    // returned by animationForKey:. Use the first displayed refresh in that
    // case, never an upcoming frame's target timestamp.
    double lower=clock->submitted;
    if (animationTime>=lower && animationTime<=now) clock->epoch=animationTime;
    else {
        // A callback can arrive several refreshes late while recording.
        // Do not rewind a running animation by that whole gap.
        clock->epoch=fmax(lower,fmin(lower+1./60.,fmin(displayed,now)));
    }
}
static inline double CCPPlaybackFraction(CCPPlayback clock,double now) {
    if (!clock.submitted) return 0;
    if (!(clock.duration>0)) return 1;
    return CCPUnit((now-(clock.epoch>0?clock.epoch:clock.submitted))/clock.duration);
}

// Preserve the exact piecewise-linear track. The first and last point of
// each plateau remain in place. No quantization of position or opacity.
typedef struct { int first,last; } CCPTrackSpan;
static inline CCPTrackSpan CCPChangingSpan(const double *v,int steps) {
    int first=0,last=steps;
    while (first<last && v[first+1]==v[first]) ++first;
    while (last>first && v[last-1]==v[last]) --last;
    return (CCPTrackSpan){first,last};
}
// Invisible content needs no animated clip. Include both endpoints of
// every interval with nonzero opacity, even when a gesture is reversed.
static inline CCPTrackSpan CCPVisibleSpan(const double *v,int steps) {
    int first=0,last=steps;
    while (first<last && v[first]==0 && v[first+1]==0) ++first;
    while (last>first && v[last]==0 && v[last-1]==0) --last;
    return (CCPTrackSpan){first,last};
}
static inline int CCPSpanIndices(CCPTrackSpan span,int steps,int *out) {
    if (span.first==span.last || steps==0) { out[0]=steps; return 1; }
    int count=0;
    if (span.first>0) out[count++]=0;
    for (int i=span.first;i<=span.last;i++) out[count++]=i;
    if (span.last<steps) out[count++]=steps;
    return count;
}

static inline CCPTrackSpan CCPTravelSpan(const CCPMotionSample *samples,int last) {
    while (last>0 && samples[last].p==samples[last-1].p &&
           samples[last].press==samples[last-1].press) --last;
    return (CCPTrackSpan){0,last};
}

// Repeated begin notifications refer to the same host transition, even
// when the opening animation has already landed and released its views.
static inline bool CCPSameTransition(bool sameHost,bool hasGate,bool current,bool requested) {
    return sameHost && hasGate && current==requested;
}

// Any state change can invalidate multiple cells. Local layout and title
// notifications are unioned and drained once on the main queue.
static inline unsigned CCPQueueCell(unsigned pending,int kind) {
    return pending | (kind>=0 && kind<CCPCount ? 1u<<kind : (1u<<CCPCount)-1u);
}

// During an interruption the render server can still be showing an earlier
// sample. Project its actual window-space bounds onto the submitted linear
// segments. Stationary overshoot samples tie, so preserve the clock there.
static inline double CCPDisplayedFraction(const CCRect *panels,int steps,CCRect shown,double estimate) {
    if (!panels || steps<1 || steps>CCPMaxSteps || !CCPFlightRectOK(shown)) return estimate;
    double best=INFINITY,fraction=estimate;
    for (int i=1;i<=steps;i++) {
        CCRect a=panels[i-1],b=panels[i];
        double dx=b.x-a.x,dy=b.y-a.y,dw=b.width-a.width,dh=b.height-a.height;
        double x=shown.x-a.x,y=shown.y-a.y,w=shown.width-a.width,h=shown.height-a.height;
        double length=dx*dx+dy*dy+dw*dw+dh*dh;
        double u=length>1e-12?CCPUnit((x*dx+y*dy+w*dw+h*dh)/length):CCPUnit(estimate*steps-(i-1));
        x-=u*dx; y-=u*dy; w-=u*dw; h-=u*dh;
        double error=x*x+y*y+w*w+h*h;
        double t=(i-1+u)/steps;
        if (error<best-1e-10 || (fabs(error-best)<=1e-10 && fabs(t-estimate)<fabs(fraction-estimate))) {
            best=error;
            fraction=t;
        }
    }
    // A mismatched hierarchy or a recycled layer is not a valid reading.
    return best<=.25?fraction:estimate;
}
