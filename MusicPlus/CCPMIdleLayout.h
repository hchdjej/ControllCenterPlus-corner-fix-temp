#pragma once
#include <math.h>

#define CCPM_IDLE_CAPTION "saoqiang"
#define CCPM_IDLE_PERIOD 2.8
#define CCPM_IDLE_STAGGER .13
enum { CCPMIdleSide=40, CCPMIdleGap=10, CCPMIdleLine=23,
       CCPMIdleHeight=CCPMIdleSide+CCPMIdleGap+CCPMIdleLine };

typedef struct { double x,y,scale; } CCPMIdleFit;
// Centre the original 40 + 10 + 23 pt artwork, moving it up if the
// user shifted the controls. Reserve space for the bounce and hit areas.
static inline CCPMIdleFit CCPMFitPrompt(double w,double h,double buttonsTop,double naturalWidth) {
    double available=fmin(h,buttonsTop);
    if (!isfinite(w) || !isfinite(h) || !isfinite(buttonsTop) || !isfinite(naturalWidth) ||
        naturalWidth<CCPMIdleSide || w<=8 || available<=6) return (CCPMIdleFit){0};
    double scale=fmin(1,fmin((w-8)/naturalWidth,(available-6)/CCPMIdleHeight));
    double height=scale*CCPMIdleHeight;
    double y=fmax(2,fmin(available-height-4,(h-height)*.5-15));
    return (CCPMIdleFit){(w-naturalWidth*scale)*.5,y,scale};
}
