#pragma once
#include "VideoPresentation.h"

// The container can stay opaque while the content animates. Ignore small
// press bounces. A single moving or disappearing tile is never sufficient.
static inline double CCVControlSignal(double alpha,double scale,double visibility) {
    if (!isfinite(alpha) || !isfinite(scale) || !isfinite(visibility)) return 1.;
    double shrinking=CCVProgress((scale-.72)/.24);
    return fmin(CCVProgress(alpha),fmin(shrinking,CCVProgress(visibility)));
}
static inline double CCVGridSignal(double common,double first,double second,bool expanded) {
    if (expanded) return 1.;
    if (!isfinite(common)) return 1.;
    if (!isfinite(first) || !isfinite(second)) first=second=1.;
    return CCVPanelOpacity(first*common,second*common,false);
}
typedef struct { double last,until; bool seen; } CCVFadeHistory;
// Some hierarchy resets restore the model opacity to one in a single
// frame after all the tiles disappeared. Do not flash the movie between
// that reset and didDisappear. A genuine reverse ramp cancels the guard.
static inline double CCVPanelSignal(CCVFadeHistory *history,CCVPhase phase,double measured,
                                    double now,bool expanded,bool returning) {
    if (phase==CCVHidden || expanded || returning) {
        *history=(CCVFadeHistory){0};
        return phase==CCVHidden ? 0.:1.;
    }
    double value=CCVProgress(measured);
    if (phase==CCVOpening) {
        *history=(CCVFadeHistory){0};
        return value;
    }
    if (phase==CCVClosing) {
        if (history->seen) value=fmin(value,history->last);
        history->last=value;history->seen=true;
        return value;
    }
    if (value>=.94 && now<history->until) { history->last=0.;return 0.; }
    if (value>=.12) history->until=0;
    if (history->seen && history->last>.045 && value<=.045)
        history->until=now+.48;
    history->last=value;history->seen=true;
    return value;
}
// If an interactive driver is absent, cap the visible closing tail.
// Cancellation is handled by the transition coordinator, never by a
// delayed block that might target the next presentation.
static inline double CCVExitDuration(double remaining) {
    return .065*CCVProgress(remaining);
}
static inline bool CCVShouldPark(bool closing,bool wallpaper,double cover,double gain) {
    return closing && (!wallpaper || cover*gain<.01);
}

// Allow a slightly late frame to keep its original clock. Moving the
// origin on every short hiccup accumulated delay during screen capture.
// For real stalls restart at 'now' instead of emitting a catch-up burst.
static inline double CCVFrameAnchor(double target,double deadline,double hold) {
    double drift=deadline-target;
    if (!isfinite(target) || !isfinite(hold) || hold<=0. || drift<0. ||
        drift>fmin(.016,hold*.35)) return deadline;
    return target;
}
// A fallback gesture ends before UIKit necessarily reports the result.
// Do not let its timeout bring back an already vanished wallpaper.
static inline bool CCVMayRecover(CCVFadeHistory history,double now,bool pending,bool stillDragging,
                                 bool nativeProgress,bool expanded,double visible) {
    return pending && !stillDragging && !nativeProgress && !expanded &&
        now>=history.until && visible>.97;
}

// Blend early on the way in, reach zero before the last bit of a close.
// A confirmed system endpoint always wins over a previous drag.
static inline double CCVEnvelope(double progress,double start,double span) {
    double x=CCVProgress((progress-start)/span);
    return x*x*(3.-2.*x);
}
static inline double CCVPanelCurve(double p,bool entering) {
    return entering?CCVEnvelope(p,0.,.48):CCVEnvelope(p,.13,.87);
}
static inline bool CCVAllowsSlot(int slot,bool settled,int expanded) {
    return !settled || slot==0 || (expanded>0 && slot==expanded);
}

// Reject a one-frame reset to 1 after the background has reached the exit
// cutoff. A reversed drag passes through intermediate values. A real
// presentation completion is handled separately even without a ramp.
static inline bool CCVAcceptProgress(CCVPhase phase,bool prior,double last,double next,
                                     bool interactive,double current,double target) {
    if (phase==CCVHidden || !isfinite(next)) return false;
    if (phase!=CCVClosing) return true;
    if (!interactive && target>current) return false;
    return !(prior && last<=.13 && next>=.999);
}
// A cancelled dismissal can be confirmed by a repeated didAppear, even
// without an intervening willAppear or a final progress update.
static inline bool CCVConfirmPanel(CCVPhase prior,CCVPhase phase,bool progress,
                                   double raw,bool waiting) {
    return CCVRestorePanel(prior,phase) || (phase==CCVPresented && prior==phase &&
           (waiting || (progress && raw<1.)));
}
// A queued window-loss check must not shut down the next presentation.
static inline bool CCVWindowLost(CCVTransition s,uint64_t ticket,bool sameCover,
                                 bool attached,bool visibleWindow) {
    return s.phase!=CCVHidden && s.generation==ticket && sameCover && !attached && !visibleWindow;
}
