#pragma once
#include <stdbool.h>
#include <math.h>

// A paused song with metadata still occupies the module. The empty prompt,
// hidden controls and the two-tap reveal are all the same idle case.
typedef enum { CCPMBGOff,CCPMBGPhoto,CCPMBGFull,CCPMBGLight } CCPMBGMode;
typedef struct {
    bool enabled, presented, attached, hasSong, hideForSong;
    bool movie, lightCopy, captured, saving, hot, reduced;
} CCPMBGInput;
static inline CCPMBGMode CCPMBGChoose(CCPMBGInput i) {
    if (!i.enabled || !i.presented || !i.attached || (i.hideForSong && i.hasSong))
        return CCPMBGOff;
    if (!i.movie || i.reduced || i.hot) return CCPMBGPhoto;
    return i.lightCopy && (i.captured || i.saving) ? CCPMBGLight : CCPMBGFull;
}
static inline double CCPMBGResume(double elapsed,double length) {
    if (!isfinite(elapsed) || !isfinite(length) || elapsed<=0 || length<=0) return 0;
    double t=fmod(elapsed,length);
    return length-t<.05?0:t;
}
