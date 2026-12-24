#pragma once
#include <math.h>
#include <stdbool.h>
// Use the same transfer curve in both directions. Its flat ends let
// the icons lead on entry and the last trace of light leave on exit.
static inline double CCGVisibility(double p) {
    if (!isfinite(p) || p<=.13) return 0;
    if (p>=.87) return 1;
    double t=(p-.13)/.74;
    return t*t*(3.-2.*t);
}
typedef enum { CCGHidden, CCGOpening, CCGShown, CCGClosing } CCGStage;
typedef struct { CCGStage stage; double alpha; bool sampled; } CCGGate;
// Dismissals can send a final spurious 1. Only real intermediate values
// may reverse an interactive close. A completed appearance is authoritative.
static inline bool CCGReadGate(CCGGate *g,double p,bool interactive) {
    if (!isfinite(p) || g->stage==CCGHidden) return false;
    if (g->stage==CCGClosing && (!interactive || (p>=.999 && g->alpha==0))) return false;
    // An explicit zero is a real hidden endpoint on entry. Do not allow
    // an automatic fallback fade to reveal a tile while the finger rests.
    double a=CCGVisibility(p);
    // While a native drag is in progress the other, lower-frequency
    // signal may not overwrite it. An idle 1 is not a drag.
    g->sampled=p<.999;
    if (a==g->alpha) return false;
    g->alpha=a;
    return true;
}
