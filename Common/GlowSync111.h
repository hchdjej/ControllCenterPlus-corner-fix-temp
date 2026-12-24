#pragma once
#include "GlowEntry58.h"

// A direction is not visibility. The background blur runs before any
// foreground content. Bound both directions by the same continuous ramp.
static inline double G111Ramp(double p) {
    if (!isfinite(p) || p<=.26) return 0;
    if (p>=.72) return 1;
    double t=(p-.26)/.46;
    return t*t*(3-2*t);
}
static inline G57Motion G111Read(G57Motion s,G58Pull *d,double p,bool interactive) {
    if (s.phase==G57Sealed || !isfinite(p) || p<0 || p>1) return s;
    G57Motion next=G58Read(s,d,p,interactive);
    if (next.phase==G57Sealed) return next;
    if (p<=.001) next.limit=0;
    else if (G58Entry(next)) {
        if (d->retracted) next.limit=0;
        else if (p<.999) next.limit=G111Ramp(p);
        // A lone endpoint can be the animation's destination. Do not
        // use it as evidence of a visible control on the first frame.
        else if (!interactive || !s.moved || s.limit<=0 || d->reversing) next.limit=s.limit;
    } else if (next.phase==G57Leaving && p<.999) {
        double value=G111Ramp(p);
        next.limit=interactive && next.interactive ? value : fmin(s.limit,value);
    }
    return next;
}
// Older overlays only report native presentation progress. Never let
// an unsampled resting endpoint substitute for a gesture fraction.
static inline double G111Legacy(double p,bool sampled) {
    return sampled && p>=0 && p<=1 ? G111Ramp(p) : 0;
}
static inline double G111Local(double alpha,double scale) {
    if (!isfinite(alpha) || !isfinite(scale) || alpha<=.001 || scale<=.01) return 0;
    return fmin(1,alpha)*fmin(1,scale/.9);
}
// The host and its ancestors already fade the crop in Core Animation.
// Only the paths BELOW that host need compensation, once per button.
static inline double G111Target(double ceiling,double local,bool measured) {
    if (!isfinite(ceiling) || ceiling<=0) return 0;
    if (measured && (!isfinite(local) || local<=.001)) return 0;
    return fmin(1,measured?fmin(ceiling,local):ceiling);
}
