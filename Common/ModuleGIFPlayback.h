#pragma once
#include "ModuleGIFPolicy.h"

typedef enum { CCGIFStill, CCGIFNormal } CCGIFProfile;
static inline CCGIFProfile CCGIFChooseProfile(bool visible,bool reduced,bool hot) {
    return (!visible || reduced || hot) ? CCGIFStill : CCGIFNormal;
}

// kCAAnimationDiscrete uses one more boundary than values. Work in
// integer milliseconds until the last normalization. No FPS resampling.
typedef struct {
    unsigned n;
    uint32_t shortest;
    double seconds;
    double time[CCPMArtSourceLimit+1];
} CCGIFSchedule;
static inline bool CCGIFPlan(const uint32_t *ms,unsigned count,CCGIFSchedule *out) {
    if (!ms || !out || count<2 || count>CCPMArtSourceLimit) return false;
    uint64_t total=0;
    uint32_t shortest=UINT32_MAX;
    for (unsigned i=0;i<count;i++) {
        if (!ms[i] || ms[i]>1200000) return false;
        if (ms[i]<shortest) shortest=ms[i];
        out->time[i]=(double)total;
        total+=ms[i];
    }
    for (unsigned i=0;i<count;i++) out->time[i]/=(double)total;
    out->time[count]=1.0;
    out->n=count;
    out->shortest=shortest;
    out->seconds=(double)total/1000.;
    return true;
}
// A hint to the compositor, never a multiplier on the GIF clock.
// Short (<1/60 s) frames can benefit from ProMotion. Do not pin the
// whole display to 120 Hz for e.g. an ordinary 20 fps animation.
static inline unsigned CCGIFPreferredHz(unsigned shortest,unsigned maximum) {
    if (!maximum || !shortest) return 0;
    unsigned desired=shortest<=16?maximum:shortest<25?60:shortest<34?40:
        shortest<42?30:shortest<50?24:shortest<67?20:shortest<100?15:10;
    return desired<maximum?desired:maximum;
}
static inline double CCGIFLoopStart(double epoch,double now,double duration) {
    if (!(duration>0) || !isfinite(duration) || !(epoch>0) || !(now>epoch)) return now;
    return now-fmod(now-epoch,duration);
}
