#pragma once
#include <stdint.h>
#include <stdbool.h>
#include <math.h>
// Display, audio acquisition, and media timestamps are independent clocks.
static inline unsigned CCPDisplay84(int maximum,bool saving,bool hot) {
    unsigned cap=maximum>0 && maximum<120?(unsigned)maximum:maximum<=0?60:120;
    unsigned limit=hot?30:saving?60:120;
    return cap<limit?cap:limit;
}
// Open the backup before a 120 ms lease expires. A brief warm-up also
// covers the interval where capture has started but audio is still routed.
static inline bool CCPPrime84(bool active,bool captured,uint64_t now,uint64_t since,uint64_t last) {
    if (!active || !captured || !since || now<since) return false;
    return now-since<650 || (last && now>=last && now-last>=42);
}
// Adjust first-order response so a pair of 120 Hz updates matches one
// 60 Hz update. Preserve exact full-step coefficients at 60 Hz and below.
static inline double CCPFraction84(double dt) {
    return dt>0 && dt<.0165?fmax(.25,dt*60.):1.;
}
static inline double CCPCoefficient84(double rate,double fraction) {
    if (fraction>=1) return rate;
    if (fabs(fraction-.5)<.001) return 1.-sqrt(1.-rate);
    return 1.-pow(1.-rate,fraction);
}
