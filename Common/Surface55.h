#pragma once
#include "GlowTransition.h"
// A lifecycle callback is authoritative. An unconfirmed animated opening
// (including a synthetic 1) is not proof that the system tiles are visible.
static inline CCGGate CCGEntry55(bool animated,double early) {
    bool sample=animated && isfinite(early) && early>=0 && early<.999;
    return (CCGGate){CCGOpening,animated?(sample?CCGVisibility(early):0):1,sample};
}
static inline bool CCGUpdate55(CCGGate *g,double value) {
    if (g->stage==CCGClosing || (g->stage==CCGOpening && !g->sampled && value>=.999)) return false;
    return CCGReadGate(g,value,false);
}
static inline double CCGSurface55(CCGGate g,bool expanded,double edge) {
    if (expanded || g.stage==CCGHidden || g.stage==CCGClosing) return 0;
    return fmin(g.alpha,edge);
}
static inline double CCGEdge55(double travel,double height) {
    if (!isfinite(travel) || !(height>0)) return 1;
    return CCGVisibility(1+travel/(height*.19));
}
// A compact model can arrive while the outer spring is still settling.
// Only the exact compact pose of this controller can use the early path.
static inline bool CCPFitReturn55(bool returning,bool sameOwner,bool expanded,
                                  double w,double h,double lastW,double lastH) {
    return returning && sameOwner && !expanded && w>0 && h>0 &&
           fabs(w-lastW)<.5 && fabs(h-lastH)<.5;
}
// The wheel has no detail outside its colour stops. Only the rotating
// gradient uses a bounded texture. Its sharp mask stays at device scale.
static inline double CCGWheelScale55(double side,double scale,bool captured) {
    double budget=captured?320.:384.;
    return side>0 && scale>0 ? fmin(scale,fmin(captured?1.25:1.5,budget/side)) : 1;
}
