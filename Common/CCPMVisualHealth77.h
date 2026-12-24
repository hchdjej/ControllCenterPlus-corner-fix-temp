#pragma once
#include <stdbool.h>
#include <stdint.h>
#include <string.h>

// A newly dated remote packet with exactly the same 64 levels can be a
// steady tone or a frozen snapshot. Prefer a changing measured source when
// possible. A time stamp alone cannot prove variation.
typedef struct {uint64_t bins[8],changed;} CCPMVariation;
static inline void CCPMObserveBands(CCPMVariation *s,const uint64_t *bins,uint64_t stamp) {
    if (!s->changed || stamp<s->changed || memcmp(s->bins,bins,sizeof(s->bins))) {
        memcpy(s->bins,bins,sizeof(s->bins));s->changed=stamp;
    }
}
static inline bool CCPMFlatBands(const CCPMVariation *s,uint64_t stamp,bool captured) {
    return s->changed && stamp>=s->changed && stamp-s->changed>=(captured?200u:480u);
}

// Per-layout, per-capture observations. Each bit is set where the actual
// path or a non-transparent particle was submitted, not upon receiving audio.
enum { CCPMPaintRing=1, CCPMPaintSpark=2, CCPMPaintSpectrum=4 };
typedef struct {
    uint64_t start,last,paint[3];
    unsigned mode,want;
} CCPMDrawing;
static inline unsigned CCPMDrawMode(bool captured,bool expanded) {
    return (captured?2u:0u)|(expanded?1u:0u);
}
static inline const char *CCPMDrawName(unsigned mode) {
    switch(mode) {
        case 0:return "com.saoqiang.controllcenter.album.paint.compact.v77";
        case 1:return "com.saoqiang.controllcenter.album.paint.expanded.v77";
        case 2:return "com.saoqiang.controllcenter.album.capture.compact.v77";
        default:return "com.saoqiang.controllcenter.album.capture.expanded.v77";
    }
}
static inline void CCPMDrawTick(CCPMDrawing *d,uint64_t t,unsigned mode,unsigned want,unsigned painted) {
    if (mode!=d->mode || want!=d->want || !d->start || t<d->last || t-d->last>800)
        *d=(CCPMDrawing){.mode=mode,.want=want,.start=t};
    d->last=t;
    for(unsigned i=0;i<3;i++) if (painted & want & (1u<<i)) d->paint[i]=t;
}
static inline uint64_t CCPMDrawWord(const CCPMDrawing *d) {
    if (!d->want || d->want>7 || !d->start || d->last<d->start+300) return 0;
    unsigned drawn=0;
    for(unsigned i=0;i<3;i++)
        if (d->paint[i] && d->last-d->paint[i]<=600) drawn|=1u<<i;
    return (d->last<<8)|(d->want<<3)|drawn;
}
