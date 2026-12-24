#pragma once
#include <math.h>
#include <stdbool.h>
#include <stdint.h>

// The module's own alpha and UIKit appearance callbacks can both stay
// at 1 during an overlay transition. This independent ceiling is fed by
// the overlay, not by the slider, movie reader, or the window.
typedef enum { G57Idle, G57Waiting, G57Entering, G57Leaving, G57Sealed } G57Phase;
typedef struct {
    G57Phase phase;
    double limit;
    bool interactive, moved;
} G57Motion;

static inline G57Motion G57Begin(bool opening,bool interactive) {
    return (G57Motion){opening?G57Entering:G57Leaving,
                       !opening && interactive ? 1. : 0.,interactive,false};
}
static inline double G57Curve(double p) {
    // The first and last rows have staggered fades. Wait for the latter
    // part of a pull before revealing, and use the same curve in reverse.
    if (!isfinite(p) || p<=.58) return 0;
    if (p>=.96) return 1;
    double x=(p-.58)/.38;
    return x*x*(3.-2.*x);
}
static inline G57Motion G57Read(G57Motion s,double p,bool interactive) {
    if (!isfinite(p) || p<0 || p>1 || s.phase==G57Sealed) return s;
    if (!interactive) {
        // An animated target is not the current visible fraction.
        // Never reveal just because the animator was sent a final 1.
        // Initial rest states can also be sent while opening. They are
        // not dismissal completions, so keep accepting the new pull.
        if (p<=.001 && (s.phase==G57Waiting ||
            (s.phase==G57Entering && !s.moved))) {s.limit=0;return s;}
        if (p<=.001) return (G57Motion){G57Sealed,0,false,false};
        if (p<.999) {
            if (s.phase==G57Idle) s=G57Begin(false,true);
            s.limit=fmin(s.limit,G57Curve(p));
        }
        return s;
    }
    if (s.phase==G57Idle || s.phase==G57Waiting) {
        if (p>=.999) return s;
        s=G57Begin(s.phase==G57Waiting,true);
    }
    if (!s.interactive) return s;
    if (p>=.999 && s.limit==0) return s;
    if (p>.001 && p<.999) s.moved=true;
    // Keep evidence of real movement until a new transition begins.
    // Returning to zero during a cancelled pull, then receiving the
    // committed zero, must seal it even if a partial sample arrives late.
    s.limit=G57Curve(p);
    return s;
}
static inline bool G57CanFinish(uint64_t current,uint64_t ticket,bool sameOwner,
                                bool sameID,bool success) {
    return current==ticket && sameOwner && sameID && success;
}
