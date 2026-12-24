#pragma once
#include <math.h>
#include <stdbool.h>

// Normalize both Apple reference dates and Unix time. Some web players
// forward Date.now() in milliseconds through their native media adapter.
static inline double CCPMStamp102(double value) {
    if (!isfinite(value) || value<=0) return 0;
    if (value>=1e11) value/=1000.;
    return value>1400000000. ? value-978307200. : value;
}

static inline double CCPMPosition102(double elapsed,double progress,double duration,bool live) {
    if (isfinite(elapsed) && elapsed>=0) return elapsed;
    return !live && duration>.1 && isfinite(duration) && isfinite(progress) &&
        progress>=0 && progress<=1 ? progress*duration : -1;
}

// A packet may be a delta, e.g. just a cover, artist, or playhead. Never
// splice across a known change of client, item, title, artist or stream.
typedef struct {
    bool newApp, skipping, sameApp, sameID, conflictingID, conflictingText;
    bool sameTitle, hasTitle, sameArtist, conflictingDuration, liveChanged;
} CCPMDelta102;
static inline bool CCPMCanMerge102(CCPMDelta102 d) {
    if (d.newApp || d.conflictingID || d.conflictingText || d.liveChanged) return false;
    if (d.sameID) return true;
    if (d.skipping || d.conflictingDuration) return false;
    return d.sameTitle || (!d.hasTitle && (d.sameApp || d.sameArtist));
}

// Require two plausible positions for the same item before inferring
// playback in the absence of both a status reply and an explicit rate.
static inline bool CCPMAdvancing102(double prior,double position,double dt,double speed) {
    if (!(dt>=.12 && dt<=4 && prior>=0 && position>prior) ||
        !isfinite(position) || !isfinite(speed) || speed<=0) return false;
    double delta=position-prior;
    return delta>=.05 && fabs(delta-speed*dt)<=fmin(.55,.08+dt*.35);
}

// Only stop an inferred session based on a stationary playhead. Explicit
// system replies and timestamped rate updates keep priority.
typedef struct { double at, position, lastMove; bool moving, stopped; } CCPMObservation102;
static inline void CCPMObserve102(CCPMObservation102 *o,double now,double position,double speed,bool reset) {
    if (reset || position<0 || !isfinite(position) || !o->at || now-o->at>4 || now<=o->at) {
        *o=(CCPMObservation102){.at=position>=0 && isfinite(position)?now:0,.position=position,.lastMove=now};
        return;
    }
    if (now-o->at<.12) return;
    o->moving=CCPMAdvancing102(o->position,position,now-o->at,speed);
    if (fabs(o->position-position)>.001) o->lastMove=now;
    o->stopped=now-o->lastMove>=3.;
    o->at=now;
    o->position=position;
}
