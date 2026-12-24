#pragma once
#include <stdbool.h>
#include <stdint.h>
#include <math.h>

// The drawing clock is shared by all consumers. Preserve real time through
// 60/30/20 Hz transitions but never replay a long suspension on the UI thread.
static inline unsigned CCPMFrameRate(bool capture,bool lowPower,bool hot) {
    return hot?20:(capture || lowPower?30:60);
}
static inline unsigned CCPMFrameSteps(double seconds) {
    if (!(seconds>=.025)) return 1;
    if (seconds>=.058333333333) return 4;
    return seconds>=.041666666666?3:2;
}
// Only the serial reader touches this state. Real frames, including silence,
// reset the retry window. Healthy and inactive sessions never reopen.
typedef struct {uint64_t due; unsigned waits;} CCPMRecovery;
static inline bool CCPMReopen(CCPMRecovery *r,uint64_t now,uint64_t seen,bool active) {
    if (!active || !seen || now<seen || now-seen<1200) {
        *r=(CCPMRecovery){0};return false;
    }
    if (now<r->due) return false;
    r->due=now+(2000ULL<<r->waits);
    if (r->waits<3) ++r->waits;
    return true;
}
