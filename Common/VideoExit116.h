#pragma once
#include "VideoMotion.h"

// The system can send a full dismissal through the transition state
// before either viewWillDisappear or setPresentationProgress: fires.
// Track only the wallpaper. A sheet transition is not a panel exit.
typedef struct {
    double limit, start, duration;
    bool tracking, committed;
} CCVExit116;

static inline double CCVExitLimit116(CCVExit116 s,double now) {
    if (!s.tracking) return 1.;
    if (!s.committed) return s.limit;
    if (s.duration<=0. || now>=s.start+s.duration) return 0.;
    double x=CCVProgress((now-s.start)/s.duration);
    return s.limit*(1.-x)*(1.-x);
}
static inline bool CCVExitSample116(CCVExit116 *s,CCVPhase phase,bool obscured,
                                    double p,bool interactive,double now,double visible) {
    if ((phase!=CCVPresented && phase!=CCVClosing) || obscured ||
        !isfinite(p) || p<0. || p>1. || !isfinite(now) || s->committed) return false;
    if (!interactive) {
        // An animation destination is not a measured frame. Finish from
        // the visible alpha, without adding a UIKit transition animation.
        if (p>.001) return false;
        double from=fmin(CCVExitLimit116(*s,now),CCVProgress(visible));
        *s=(CCVExit116){from,now,CCVExitDuration(from),true,true};
        return true;
    }
    // Avoid a reset to one between the last sample and didDisappear.
    // A genuine reverse drag can still pass through intermediate values.
    double value=CCVPanelCurve(p,false);
    if ((p>=.999 && (!s->tracking || s->limit<=.001)) ||
        (s->tracking && s->limit==value)) return false;
    *s=(CCVExit116){value,now,0,true,false};
    return true;
}
static inline double CCVExitGain116(double grid,double limit,double inherited) {
    double target=fmin(grid,limit);
    if (target<=.001) return 0.;
    return CCVBackdropGain(target,inherited);
}

// Broaden the edge only for the two known dismissal gestures. Ordinary
// scroll gestures are excluded by the UIKit observer before this point.
static inline bool CCVExitDirection116(bool known,double distanceFromBottom,
                                       double height,double dx,double dy) {
    return isfinite(height) && height>0 && isfinite(dx) && isfinite(dy) &&
        dy<0 && fabs(dx)<=fabs(dy) &&
        (known || (isfinite(distanceFromBottom) && distanceFromBottom<=fmin(100.,height*.16)));
}
