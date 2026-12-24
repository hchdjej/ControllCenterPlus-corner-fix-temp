#pragma once
#include "VideoMotion.h"

// A presentation fraction is not a direction. In particular a zero can be
// emitted while the panel is appearing, even after viewDidAppear. Only a
// dismissal event or an upward pan can give samples ownership of the image.
typedef struct {
    bool tracking, committed, sampled, rowsReady;
    double drag, start, from, last;
} CCVPanel117;

static inline bool CCVArm117(CCVPanel117 *s,CCVPhase phase,bool sheet) {
    if (sheet || (phase!=CCVPresented && phase!=CCVClosing) || s->committed) return false;
    if (!s->tracking) *s=(CCVPanel117){.tracking=true,.drag=1,.last=1,.rowsReady=s->rowsReady};
    return true;
}
static inline bool CCVDrag117(CCVPanel117 *s,double raw) {
    if (!s->tracking || s->committed || !isfinite(raw) || raw<0 || raw>1) return false;
    // Endpoint-only notifications often carry the animator's destination.
    // Let the visible rows drive that case until a real commit arrives.
    if (!s->sampled && (raw<=.001 || raw>=.999)) return false;
    if (s->sampled && s->drag<=.001 && raw>=.999) return false;
    s->sampled=true;
    s->drag=CCVEnvelope(raw,0,1);
    return true;
}
static inline bool CCVCommit117(CCVPanel117 *s,double now,double shown) {
    if (!s->tracking || s->committed || !isfinite(now) || !isfinite(shown)) return false;
    s->start=now;
    s->from=s->last=fmin(s->last,CCVProgress(shown));
    s->committed=true;
    return true;
}
static inline double CCVFrame117(CCVPanel117 *s,CCVPhase phase,bool sheet,double rows,double now) {
    if (phase==CCVHidden) return 0;
    if (phase==CCVOpening || sheet) return 1;
    // A permanently scaled theme or a cold layout can return zero even
    // when visible. Require a normal baseline before trusting these rows.
    if (isfinite(rows) && rows>=.96) s->rowsReady=true;
    if (!s->tracking) return 1;
    double grid=s->rowsReady && isfinite(rows)?CCVProgress(rows):1;
    if (!s->committed) {
        // One opacity, never the product of a wrapper fade and a second
        // independent limit. A live reverse drag may raise it again.
        s->last=fmin(grid,s->drag);
    } else {
        // Follow the visible rows. With an opaque or missing grid, bound
        // the tail to one short transition independent of decoder cadence.
        // Keep the first two 60 Hz frames for the staggered row animation.
        double dt=isfinite(now)?now-s->start:0;
        double cap=s->from*(1.-CCVEnvelope(dt,.032,.178));
        s->last=fmin(s->last,fmin(grid,cap));
    }
    return s->last;
}
