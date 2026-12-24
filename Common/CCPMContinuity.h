#pragma once
#include <stdbool.h>
#include <math.h>

// Overlay callbacks are local to SpringBoard. Only panels actually inside
// the presented overlay should resume. A later dismissal wins over a retry.
#define CCPMHostShown @"com.saoqiang.controllcenter.musicplus.shown"
#define CCPMHostClosing95 @"com.saoqiang.controllcenter.musicplus.closing95"
#define CCPMHostQuery95 @"com.saoqiang.controllcenter.musicplus.query95"
#define CCPMHostGone @"com.saoqiang.controllcenter.musicplus.gone"

// Use hysteresis during an interactive close. UIKit can send the fully
// presented value several times before committing the transition.
static inline bool CCPMHoldCorner95(bool held,double progress) {
    if (!isfinite(progress) || progress<0 || progress>1) return held;
    return held ? progress<.999 : progress<.97;
}
static inline bool CCPMCanReattach(bool visible,bool wasDetached,bool hostContains,
                                   bool onScreen,bool moving,bool picking) {
    return !visible && (wasDetached || hostContains) && onScreen && !moving && !picking;
}
static inline bool CCPMMissedClock(bool active,double last,double now) {
    return active && last>0 && now>last+.80;
}
// Only the rear orbit backing surface may wait. Always update the artwork,
// ring, particles, front layer and spectrum at each actual display callback.
static inline bool CCPMDeferPaint(bool paced,double now,double target,double last) {
    return paced && target>0 && target-now<.003 && last>0 && now>=last && now-last<.050;
}
// A current, explicit rate is a fallback only for a missing playing reply.
// Do not extrapolate a stale timestamp or invent track duration.
static inline bool CCPMCanUseRate(double rate,double stamp,double now) {
    if (stamp>1400000000.) stamp-=978307200.;
    return isfinite(rate) && fabs(rate)<=16 && stamp>0 && stamp<=now+.5 && now-stamp<=3.;
}

// Drive motion from the display's monotonic timeline rather than CPU jitter.
// Avoid going backwards if a display is replaced during screen capture.
static inline double CCPMDisplayTime(double target,double stamp,double now,double prior) {
    double t=isfinite(target) && target>0 && fabs(target-now)<.2 ? target : stamp;
    if (!(t>0) || !isfinite(t) || fabs(t-now)>.2) t=now;
    return t<prior && prior-t<.2 ? prior:t;
}
static inline double CCPMDisplayDelta(double current,double prior) {
    return prior>0 && current>prior ? fmin(.1,current-prior):0;
}
