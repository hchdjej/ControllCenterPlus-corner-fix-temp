#pragma once
#include <math.h>
#include <stdbool.h>

// Keep updating the full envelopes under the artwork. Rebuild the path
// only for changes in its visible part. Cap, layout and layer changes
// force a redraw independently through the track's dirty flag.
static inline bool CCPMVisibleBarsChanged80(const double *current,const double *drawn,
                                            const double *limits,unsigned count,double threshold) {
    for(unsigned i=0;i<count;i++) {
        if (fabs(current[i]-drawn[i])<threshold) continue;
        double cap=limits[i]>0?limits[i]:32;
        if (fabs(fmin(current[i],cap)-fmin(drawn[i],cap))>=threshold) return true;
    }
    return false;
}
