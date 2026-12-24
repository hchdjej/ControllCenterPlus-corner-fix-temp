#pragma once
#include <stdbool.h>
#include <math.h>

typedef struct {
    double baseTime, baseElapsed, duration, rate;
    double seekHoldUntil, pendingAt, pendingElapsed;
    bool playing, pending;
    double transitionProgressGuardUntil;
} CCPMTimebase;

static inline double CCPMClampPosition(double t, double duration) {
    if (!isfinite(t) || t < 0) return 0;
    return duration > 0.1 && t > duration ? duration : t;
}

static inline double CCPMPredicted(const CCPMTimebase *c, double now) {
    double dt = c->playing ? fmax(now - c->baseTime, 0.) : 0.;
    return CCPMClampPosition(c->baseElapsed + dt * c->rate, c->duration);
}

// A partial update for the same item may omit the playback rate. Use the
// known podcast/audiobook speed for timestamp projection but never transfer
// that speed to a new song. Explicit zero still means paused.
static inline double CCPMMetadataRate(const CCPMTimebase *c, double reported, bool newTrack) {
    if (isfinite(reported) && fabs(reported) <= 16) return reported;
    if (!c->playing) return 0;
    return !newTrack && isfinite(c->rate) && fabs(c->rate) > .001 && fabs(c->rate) <= 16 ? c->rate : 1;
}

static inline void CCPMAnchor(CCPMTimebase *c, double elapsed, double now) {
    c->baseTime = now;
    c->baseElapsed = CCPMClampPosition(elapsed, c->duration);
    c->pendingAt = c->pendingElapsed = 0; c->pending = false;
}

static inline void CCPMLocalSeek(CCPMTimebase *c, double elapsed, double now) {
    CCPMAnchor(c, elapsed, now);
    c->seekHoldUntil = now + 0.75;
}

static inline void CCPMLocalSkip(CCPMTimebase *c, double now) {
    // A seek on the old song must not mask the next position report.
    c->seekHoldUntil = 0;
    CCPMAnchor(c, 0, now);
}

typedef enum {
    CCPMPlayUnchanged, CCPMPlayDeferPause, CCPMPlayChange
} CCPMPlayDecision;

// ARM64 0x204c8/0x215a4 acknowledge the requested state on the first
// matching reply. 0x21664 suppresses spurious pauses during expansion.
// The local command sets its target and deadline before the first change.
static inline CCPMPlayDecision CCPMPlayingUpdate(const CCPMTimebase *c, bool playing,
                                            bool target, double *until, double now) {
    bool pending = now < *until;
    if (pending && playing != target) return CCPMPlayUnchanged;
    if (!pending || c->playing == playing) *until = 0;
    if (c->playing == playing) return CCPMPlayUnchanged;
    if (!playing && !pending && now < c->transitionProgressGuardUntil)
        return CCPMPlayDeferPause;
    return CCPMPlayChange;
}

// The two-sample backward correction corresponds to the arm64 method at 0x19040.
// Reject isolated stale packets during scrubbing and just after a local seek.
static inline bool CCPMConfirmRewind(CCPMTimebase *c, double t, double predicted, double now) {
    if (now < c->transitionProgressGuardUntil || now < c->seekHoldUntil || predicted - t < (c->playing ? .55 : .20)) {
        c->pendingAt = c->pendingElapsed = 0; c->pending = false;
        return false;
    }
    double dt = now - c->pendingAt;
    if (c->pending && c->pendingAt > 0 && dt > .03 && dt < .9 &&
        fabs(t - (c->pendingElapsed + (c->playing ? dt : 0))) < .85) {
        c->pendingAt = c->pendingElapsed = 0; c->pending = false;
        return true;
    }
    c->pending = true;
    c->pendingAt = now;
    c->pendingElapsed = t;
    return false;
}

static inline void CCPMAcceptRemoteTime(CCPMTimebase *c, double observed, double now, bool newTrack) {
    if (newTrack) {
        c->seekHoldUntil = 0;
        CCPMAnchor(c, observed, now);
        return;
    }
    if (!isfinite(observed) || observed < 0 || now < c->seekHoldUntil) return;
    double predicted = CCPMPredicted(c, now);
    double delta = observed - predicted;
    // A paused player can alternate between rounded and fractional times.
    // Ignore both directions within 200 ms (0x24ee0–0x24ef4).
    if (!c->playing && fabs(delta) <= .20) {
        c->pendingAt = c->pendingElapsed = 0; c->pending = false;
    } else if (delta < (c->playing ? -.55 : -.20)) {
        if (CCPMConfirmRewind(c, observed, predicted, now)) CCPMAnchor(c, observed, now);
    } else if (!c->playing || delta > 1.35) {
        CCPMAnchor(c, observed, now);
    } else {
        c->pendingAt = c->pendingElapsed = 0; c->pending = false;
    }
}

// NSDate and CFAbsoluteTime are both relative to 2001-01-01. Some apps
// publish Unix seconds instead. Discard implausible timestamp corrections.
static inline double CCPMTimeSinceMetadata(double stamp, double now) {
    if (!isfinite(stamp) || stamp <= 0) return 0;
    if (stamp > 1400000000.) stamp -= 978307200.;
    double dt = now - stamp;
    return dt > 0 && dt <= 43200 ? dt : 0;
}

