#pragma once
#include <stdbool.h>
#include <stdint.h>
#include <math.h>
// Hysteresis for overloaded frames. Coalesce optional rear-layer repaints and
// only lower the cadence of the heavy decoration, not gestures or seek time.
typedef struct { unsigned bad,good;bool reduced; } CCPMRenderBudget;
static inline bool CCPMTightFrame(CCPMRenderBudget *s,double dt,unsigned hz,double headroom) {
    if (!hz || !(dt>0) || dt>.5) { *s=(CCPMRenderBudget){0};return false; }
    if (dt*hz>1.45 || headroom<.001) {
        s->good=0;
        if (s->bad<4) ++s->bad;
        if (s->bad>=3) s->reduced=true;
    } else {
        if (s->bad) --s->bad;
        if (s->good<hz) ++s->good;
        if (s->good>=hz) s->reduced=false;
    }
    return s->reduced;
}
