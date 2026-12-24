#pragma once
#include <math.h>
#include <stdbool.h>

// Keep the source decoder on its PTS clock. Only the deadline of an
// admitted sample can move, by at most half one source frame. The sequence
// of images, playback length and policy chosen by CCVSubmitLoop114 remain
// unchanged. Fall back to PTS on VFR material, stalls and rate switches.
typedef struct { double index,deadline,rate; unsigned target; } CCVPhaseClock119;
static inline double CCVPresent119(CCVPhaseClock119 *c,double media,double due,
                                    double now,double hold,double rate,unsigned target) {
    if (!target || !isfinite(media) || !isfinite(rate) || !isfinite(hold) ||
        !isfinite(due) || !isfinite(now) || rate<=target || rate>60 ||
        fabs(hold*rate-1.)>.02) {
        *c=(CCVPhaseClock119){0};
        return due;
    }
    double index=floor(media*target+.5*target/rate+1.e-7);
    double next=c->deadline+1./target;
    if (c->target!=target || c->rate!=rate || index!=c->index+1. ||
        fabs(next-due)>.501/rate || next<now-.002) next=due;
    *c=(CCVPhaseClock119){index,next,rate,target};
    return fmax(now,next);
}
