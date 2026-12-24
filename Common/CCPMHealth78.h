#pragma once
#include <stdbool.h>
#include <stdint.h>
// Two recording modes keep independent, short-lived diagnostics. No app
// identity, audio contents or track metadata leave the visible meter.
typedef struct {
    uint64_t window,last,lastLive,seen[4];
    unsigned frames,hz,source,gap,mode;
} CCPMHealth78;
static inline const char *CCPMHealthName78(unsigned mode) {
    return mode==3?"com.saoqiang.controllcenter.album.capture.large.health78":
                   "com.saoqiang.controllcenter.album.capture.small.health78";
}
// Count unique selected packets, not display callbacks. Returning to a
// cached sample after a source switch must not credit it a second time.
static inline void CCPMHealthPacket80(CCPMHealth78 *h,uint64_t t,unsigned mode,unsigned source,uint64_t acquired) {
    if (!t || mode<2 || mode>3) { *h=(CCPMHealth78){0};return; }
    if (!h->window || h->mode!=mode || t<h->last) {
        *h=(CCPMHealth78){.mode=mode,.last=t,.window=t,.lastLive=t};
    }
    if (source && source<=4 && acquired>h->seen[source-1]) {
        if (t>h->last) ++h->frames;
        h->seen[source-1]=acquired;
    }
    h->last=t;
    uint64_t elapsed=t-h->window;
    if (elapsed>=1000) {
        uint64_t rate=(h->frames*1000ull+elapsed/2)/elapsed;
        h->hz=rate>127?127:(unsigned)rate;
        h->window=t;h->frames=0;
    }
    if (source && source<=4) {h->source=source;h->lastLive=t;h->gap=0;}
    else {
        uint64_t gap=(t-h->lastLive)/100;
        h->gap=gap>16383?16383:(unsigned)gap;
    }
}
static inline void CCPMHealthTick78(CCPMHealth78 *h,uint64_t t,unsigned mode,unsigned source) {
    CCPMHealthPacket80(h,t,mode,source,source?t:0);
}
static inline uint64_t CCPMHealthWord78(const CCPMHealth78 *h) {
    return h->last && h->last<(1ull<<40) && h->mode>=2 ?
        (h->last<<24)|(h->gap<<10)|(h->hz<<3)|h->source:0;
}
// Keep geometry and sampling at the display cadence. The slower varying
// gradient does not need 50 new color assignments on every captured tick.
static inline bool CCPMParticleTint78(bool dirty,bool gradient,bool paced,double last,double now) {
    return dirty || (gradient && (!paced || last<=0 || now<last || now-last>=.060));
}
