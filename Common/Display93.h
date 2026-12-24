#pragma once
#include <stdbool.h>
#include <math.h>
#include "Cadence84.h"

// One interval may span a fractional number of 60 Hz simulation steps.
// Split into equal bounded steps. A 25 ms interval is 1.5, not 2 ticks.
typedef struct { unsigned count; double fraction; } CCPMInterval93;
static inline CCPMInterval93 CCPMIntervalFor93(double dt) {
    double frames=dt>0 && isfinite(dt)?fmin(4.,dt*60.):1.;
    double nearest=round(frames);
    if (nearest>=1 && fabs(frames-nearest)<.00001) frames=nearest;
    unsigned count=(unsigned)ceil(frames);
    return (CCPMInterval93){count,frames/count};
}
static inline unsigned CCPMMinimum93(unsigned fps) {
    return fps>=120?80:fps<60?fps:60;
}
// Keep ProMotion as the target during recording, but let the compositor
// fall back to 60 Hz without forcing a second display clock.
static inline unsigned CCPMinimum114(unsigned hz,bool capturing) {
    return capturing && hz>60?60:CCPMMinimum93(hz);
}
static inline double CCPMSpinPhase93(double origin,double elapsed,double speed) {
    return fmod(origin+fmax(0,elapsed)*fmin(5.,fmax(.2,speed))*6.283185307179586/18.,6.283185307179586);
}
// A single coefficient across an interval is exact for a constant target.
static inline double CCPMBar93(double height,double target,unsigned index,unsigned count,
                               CCPMInterval93 interval) {
    double middle=count/2?count/2:1;
    double distance=fabs((double)index-middle)/middle;
    double delta=2+30*fmin(1.,fmax(0.,target))-height;
    double rate=delta>0?.38+distance*.2:.08+distance*.1;
    double part=CCPCoefficient84(rate,interval.fraction);
    double d=1.-part;
    if (interval.count==2) part=1.-d*d;
    else if (interval.count==3) part=1.-d*d*d;
    else if (interval.count==4) part=1.-d*d*d*d;
    return fmin(32.,fmax(2.,height+delta*part));
}
