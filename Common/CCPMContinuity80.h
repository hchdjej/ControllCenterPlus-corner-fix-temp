#pragma once
#include "../MusicPlus/AlbumSignal.h"

// Receipt intervals, sample ages and track identity are different things.
// Two consecutive on-time deliveries qualify a previously intermittent
// producer. Never update this state when merely redrawing a cached sample.
typedef struct { uint64_t stamp; unsigned debt; } CCPMDelivery80;
static inline void CCPMArrival80(CCPMDelivery80 *d,uint64_t stamp) {
    if (!stamp || stamp<d->stamp) *d=(CCPMDelivery80){0};
    if (stamp==d->stamp) return;
    if (d->stamp) {
        uint64_t dt=stamp-d->stamp;
        if (dt>120) d->debt=2;
        else if (dt>75) { if (d->debt<2) ++d->debt; }
        else if (d->debt) --d->debt;
    }
    d->stamp=stamp;
}

enum { CCPMAbsent80,CCPMSteady80,CCPMDelayed80,CCPMReady80 };
static inline unsigned CCPMGrade80(uint64_t now,uint64_t start,uint64_t stamp,double level,
                                    bool repeated,bool captured,const CCPMDelivery80 *delivery) {
    if (!start || stamp<start || !CCPMRecent(now,stamp,120) || !(level>0 && level<=1))
        return CCPMAbsent80;
    if (repeated) return CCPMSteady80;
    // On a recording, leave at least one display tick to prime the backup
    // before 120 ms. A usable slow frame is still valuable if it is alone.
    if (captured && (now-stamp>=64 || (delivery && delivery->debt))) return CCPMDelayed80;
    return CCPMReady80;
}
static inline enum CCPMSource CCPMPick80(uint64_t now,uint64_t a,unsigned gradeA,
                                         uint64_t b,unsigned gradeB,uint64_t local,
                                         enum CCPMSource empty) {
    if (gradeA==CCPMReady80) return CCPMDirect;
    if (gradeB==CCPMReady80) return CCPMWave;
    bool first=gradeA>gradeB || (gradeA==gradeB && a>=b);
    unsigned grade=first?gradeA:gradeB;
    uint64_t main=first?a:b;
    if (CCPMRecent(now,local,120) && (grade<CCPMDelayed80 || local>=main || now-local<64))
        return CCPMLocal;
    return grade?(first?CCPMDirect:CCPMWave):empty;
}
static inline bool CCPMProbing80(uint64_t stamp,uint64_t now,bool paced) {
    return paced && CCPMRecent(now,stamp,120) && now-stamp>=64;
}
