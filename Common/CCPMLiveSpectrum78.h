#pragma once
#include "../Audio/CCPMMeasured.h"
// One slot of already measured frequency magnitudes. No sample history,
// PCM, disk access, notification traffic or new display timer.
typedef struct {
    float bins[FMFFTSize];
    size_t count;
    uint64_t acquired;
    double rate;
} CCPMNativeSlot;
static inline bool CCPMNativePush(CCPMNativeSlot *s,const float *x,size_t n,double rate,
                                  uint64_t t,bool paced) {
    if (!x || !t || n<2 || !(rate>1000 && rate<=768000) ||
        (s->acquired && (t<=s->acquired || t-s->acquired<(paced?31u:16u)))) return false;
    if (n>FMFFTSize) n=FMFFTSize;
    memcpy(s->bins,x,n*sizeof(float));
    s->count=n;s->rate=rate;s->acquired=t;
    return true;
}
static inline bool CCPMNativeRead(CCPMLocalProfile *p,const CCPMNativeSlot *s,uint64_t now) {
    if (!s->acquired || s->acquired<=p->acquired || s->acquired>now || now-s->acquired>120 ||
        s->count<2 || s->count>FMFFTSize) return false;
    FMProfile packet;
    if (!CCPMMeasure(&p->dsp,s->bins,s->count,s->rate,true,false,s->acquired*.001,s->acquired,&packet))
        return false;
    CCPMLocalUnpack(p,&packet,s->acquired);
    return p->acquired!=0;
}
#ifdef __OBJC__
@protocol CCPMLiveBands78
+ (BOOL)openSpectrum78:(BOOL)paced;
+ (BOOL)latestSpectrum78:(CCPMNativeSlot *)out after:(uint64_t)stamp now:(uint64_t)now paced:(BOOL)paced;
+ (void)closeSpectrum78;
@end
#endif
