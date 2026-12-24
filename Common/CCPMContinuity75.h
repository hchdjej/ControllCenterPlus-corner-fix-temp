#pragma once
#include <stdbool.h>
#include <stdint.h>
#include <string.h>
#include <math.h>

// TouchDown and TouchUpInside must belong to one stable presentation.
// VoiceOver and keyboard activation do not need a physical touch sequence.
typedef struct { unsigned down; } CCPMPressGate;
static inline void CCPMPressStart(CCPMPressGate *g,unsigned key,bool allowed) {
    if(key>=3)return;
    unsigned bit=1U<<key;
    g->down=allowed ? g->down|bit : g->down&~bit;
}
static inline bool CCPMPressEnd(CCPMPressGate *g,unsigned key,bool physical,bool allowed) {
    if(key>=3)return false;
    unsigned bit=1U<<key;
    bool valid=!physical || (g->down&bit)!=0;
    g->down&=~bit;
    return allowed && valid;
}
// A resizing consumer can read the previous measured FFT at any output
// width. Change the actual frequency bank once the width settles.
typedef struct { unsigned target; uint64_t since; } CCPMWidthRequest;
static inline unsigned CCPMSettledWidth(CCPMWidthRequest *r,unsigned current,unsigned desired,uint64_t now) {
    if (!desired || !current || desired==current) {
        *r=(CCPMWidthRequest){0};return desired;
    }
    if (r->target!=desired || now<r->since) *r=(CCPMWidthRequest){desired,now};
    if(now-r->since<(desired<current?150u:90u))return current;
    *r=(CCPMWidthRequest){0};
    return desired;
}
// Interpolate only the previous measured display envelope. The new input
// remains the live signal chosen by the meter. No energy is synthesized.
static inline void CCPMResizeEnvelope(double *heights,unsigned old,unsigned n) {
    if(!heights || !n || !old || old>96 || n>96 || n==old)return;
    double prev[96];memcpy(prev,heights,old*sizeof(double));
    for(unsigned i=0;i<n;i++) {
        double x=n==1?.5*(old-1):i*(old-1.)/(n-1.);
        unsigned l=(unsigned)x,r=l+1<old?l+1:l;
        heights[i]=prev[l]+(prev[r]-prev[l])*(x-l);
    }
}
static inline bool CCPMBriefMove(double last,double now) {
    return last>0 && now>=last-.1 && now<=last+.12;
}
// Only wait on the surface when one frame really is pending. Keep the
// polling rate below the video cadence after the first couple of retries.
static inline double CCPMWaitForSurface(unsigned misses) {
    return misses==0?1./60.:misses==1?1./30.:1./15.;
}
