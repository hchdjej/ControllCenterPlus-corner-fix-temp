#pragma once
#include <math.h>
#include <stdbool.h>
#include <stdint.h>
#include <string.h>
#include "CCPMVisualHealth77.h"

// The first nine words carry 72 fixed mixer bins. Ignore width, optional
// RMS and changing metadata. Resizing the sheet is not a new sound.
static inline void CCPMObserveMixer79(CCPMVariation *s, uint64_t *tail,
                                      const uint64_t words[9], uint64_t stamp) {
    if (*tail!=words[8]) { *tail=words[8]; s->changed=0; }
    CCPMObserveBands(s,words,stamp);
}

// System FFT callbacks can keep renewing an unchanged row even while an
// independent analyzer has newer data. A steady tone is still a valid
// fallback when nothing else changes. Do not stretch its acquisition time.
typedef struct { float last[64]; uint64_t changed,seen; } CCPMFFTWatch79;
static inline void CCPMFFTUpdate79(CCPMFFTWatch79 *s,const float *values,uint64_t t) {
    if (!s->changed || t<s->seen || t-s->seen>120 || memcmp(s->last,values,sizeof(s->last))) {
        memcpy(s->last,values,sizeof(s->last));s->changed=t;
    }
    s->seen=t;
}
static inline bool CCPMFFTFlat79(const CCPMFFTWatch79 *s,bool paced) {
    return s->changed && s->seen>=s->changed && s->seen-s->changed>=(paced?200u:480u);
}

// Project each measured band into one radial bucket, then mirror it.
// Sparse frames cannot fall between samples even on a very narrow tile.
// The peak retains short transients and the mean limits saturation.
// Uses only the selected packet, without a second FFT or a display clock.
static inline void CCPMProject79(const float *raw,unsigned bands,double *out,unsigned n) {
    if (!n || n>96 || !bands || bands>96) return;
    const unsigned center=n/2, groups=center+1;
    double mirrored[96]={0};
    for (unsigned i=0;i<groups;i++) {
        unsigned lo=i*bands/groups,hi=(i+1)*bands/groups;
        if (hi==lo) ++hi;
        double peak=0,sum=0;
        for (unsigned k=lo;k<hi;k++) {
            double x=raw[k];
            if (!(x>0 && x<=1)) continue;
            if (x>peak) peak=x;
            sum+=x;
        }
        double level=(.65*peak+.35*sum/(hi-lo))*(1.-.5*i/groups);
        mirrored[center-i]=level;
        if(center+i<n) mirrored[center+i]=level;
    }
    for (unsigned i=0;i<n;i++)
        out[i]=.70*mirrored[i]+.15*(mirrored[i?i-1:0]+mirrored[i+1<n?i+1:i]);
}
static inline bool CCPMEmpty79(const double *values,unsigned n) {
    for (unsigned i=0;i<n;i++) if (values[i]>0) return false;
    return true;
}
