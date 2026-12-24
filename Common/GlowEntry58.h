#pragma once
#include "GlowOverlay57.h"

// Entry and dismissal have different evidence. A system presentation
// gesture identifies the direction. Let the native host reveal its own
// glow with its content, without multiplying two independent fades.
typedef struct {
    bool finger, descending, retracted, reversing;
    double extreme;
} G58Pull;
static inline bool G58Entry(G57Motion s) {
    return s.phase==G57Entering || s.phase==G57Waiting;
}
// Follow a genuine reversal even if a dismissal notification is missing.
// Compare against the last extremum, not the previous frame, so a slow
// drag is treated the same as a flick. Ignore small spring oscillations.
static inline void G58Direction(G58Pull *d,double p) {
    if (d->reversing) {
        if (p>d->extreme+.04) {d->reversing=false;d->extreme=p;}
        else d->extreme=fmin(p,d->extreme);
    } else {
        if (p<d->extreme-.04) {d->reversing=true;d->extreme=p;}
        else d->extreme=fmax(p,d->extreme);
    }
}
static inline G57Motion G58Read(G57Motion s,G58Pull *d,double p,bool interactive) {
    if (!G58Entry(s)) return G57Read(s,p,interactive);
    if (!isfinite(p) || p<0 || p>1) return s;
    if (p<=.001) {
        // A fresh opening often starts with a resting zero. A return
        // to zero after movement always wins over any pending finish.
        if (!s.moved && d->descending) return s;
        if (s.moved && !interactive) return (G57Motion){G57Sealed,0,false,false};
        if (s.moved) {d->extreme=0;d->reversing=true;}
        s.limit=0;
        return s;
    }
    if (d->retracted) return s;
    if (p>=.999) {
        // A target from a non-interactive animation alone does not prove
        // visibility. A real swipe may jump from zero to one immediately.
        if (!d->reversing && (d->descending || interactive ||
            (s.interactive && s.phase==G57Entering))) {
            s.limit=1;
            if (interactive) {s.moved=true;d->extreme=1;}
        }
        return s;
    }
    if (s.phase==G57Waiting) s=G57Begin(true,interactive);
    s.interactive |= interactive;
    s.moved=true;
    G58Direction(d,p);
    if (d->reversing) s.limit=fmin(s.limit,G57Curve(p));
    else if (d->descending) s.limit=1;
    else {
        // Fallback for controllers which never send a gesture. Protect the
        // initial blank interval of an uncorroborated overlay sample.
        double t=fmin(1.,fmax(0.,(p-.26)/.09));
        s.limit=t*t*(3.-2.*t);
    }
    return s;
}
