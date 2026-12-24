#pragma once
#include "FMDSP.h"
#include "FMEnergy.h"
#include "FMDisplayDSP.h"

// No update to the spectrum clock on a failed or silent measurement.
// In particular a muted FFT must not suppress a simultaneous live waveform.
typedef struct {
    FMEnvelope env,amplitude;
    double quiet,live;
} CCPMMeasured;
static inline bool CCPMCanMeasure(const CCPMMeasured *m,double now,bool fft,bool paced) {
    return (fft || !(m->env.lastFFT>0 && now-m->env.lastFFT<=.120)) &&
        !FMFrameTooSoon(m->live,now) && !FMDeferForPower(m->live,now,paced);
}
static inline bool CCPMMeasure(CCPMMeasured *m,const float *x,size_t n,double rate,
                               bool fft,bool paced,double now,uint64_t seq,FMProfile *frame) {
    if (!x || !frame || n<2 || !isfinite(now) || now<=0 ||
        !CCPMCanMeasure(m,now,fft,paced)) return false;
    if (n>FMFFTSize) n=FMFFTSize;
    bool present=false;
    for (size_t j=0;j<n;j++) if (isfinite(x[j]) && fabsf(x[j])>1.e-12f) {present=true;break;}
    if (!present) {
        if ((m->quiet && now-m->quiet<.10) || (m->live && now-m->live<.060)) return false;
        m->quiet=now;
        *frame=(FMProfile){.metadata=seq & FMSequenceMask};
        return true;
    }
    FMEnvelope *bank=fft?&m->env:&m->amplitude;
    if (bank->edgeCount && (bank->edgeCount!=(int)n || bank->edgeRate!=rate))
        memset(bank,0,sizeof(*bank));
    double previousFFT=bank->lastFFT,previousUpdate=bank->lastUpdate;
    FMProfile result;
    if (!FMAnalyze(bank,x,n,rate,fft,now,seq,&result)) return false;
    uint64_t peak=0;
    for(unsigned i=0;i<FMWordCount;i++)peak|=result.words[i];
    if (!peak) {
        // DC-only or out-of-band input must not own the priority window.
        bank->lastFFT=previousFFT;bank->lastUpdate=previousUpdate;
        return false;
    }
    m->live=now;*frame=result;
    return true;
}

// A view setter can run repeatedly with exactly the same stored array.
// Unlike newly acquired FFT samples this does not prove continued playback.
// Keep the two setter histories separate. An unchanged row must not keep
// the remote channel ahead of an independently updating local analyzer.
typedef struct { size_t count; float last[FMFFTSize]; } CCPMWaveRow;
static inline bool CCPMMeasureRow(CCPMMeasured *m,CCPMWaveRow *row,const float *x,size_t n,
                                  bool paced,double now,uint64_t seq,FMProfile *frame) {
    if (!row || !x || n<2 || n>FMFFTSize) return false;
    if (row->count==n && !memcmp(row->last,x,n*sizeof(float))) return false;
    if (!CCPMMeasure(m,x,n,0,false,paced,now,seq,frame)) return false;
    memcpy(row->last,x,n*sizeof(float));row->count=n;
    return true;
}

// Local profile from the Now Playing controller. Its input may be updated in
// place. Re-reading an unchanged object never prolongs a signal's validity.
typedef struct {
    CCPMMeasured dsp;
    uint64_t acquired;
    float cache[FMFFTSize],raw[FMLevelCount],beat;
    size_t count;
    unsigned barCount;
    float ring[72],bars[96];
} CCPMLocalProfile;
static inline void CCPMLocalUnpack(CCPMLocalProfile *p,const FMProfile *packet,uint64_t now) {
    p->beat=FMUnpack(packet,p->raw);
    float scaled[72];
    for(unsigned i=0;i<72;i++)scaled[i]=FMResample(p->raw,i,72,true);
    FMRingShape(scaled,p->ring);
    p->barCount=0;
    p->acquired=p->dsp.live==now*.001?now:0;
}
static inline bool CCPMLocalAccept(CCPMLocalProfile *p,const float *x,size_t n,uint64_t now,bool paced) {
    if (!x || !now || n<2 || n>FMFFTSize) return false;
    if (p->count==n && !memcmp(p->cache,x,n*sizeof(*x))) return false;
    FMProfile packet;
    if (!CCPMMeasure(&p->dsp,x,n,0,false,paced,now*.001,now,&packet))return false;
    memcpy(p->cache,x,n*sizeof(*x));p->count=n;
    CCPMLocalUnpack(p,&packet,now);
    return p->acquired!=0;
}
static inline bool CCPMLocalCurrent(const CCPMLocalProfile *p,uint64_t now) {
    return p->acquired && now>=p->acquired && now-p->acquired<=120;
}
static inline void CCPMLocalColumns(CCPMLocalProfile *p,double *out,unsigned count) {
    if (!count || count>96) return;
    if (p->barCount!=count) {
        float scaled[96];
        for(unsigned i=0;i<count;i++)scaled[i]=FMResample(p->raw,i,count,true);
        FMBarShape(scaled,p->bars,count);
        p->barCount=count;
    }
    for (unsigned i=0;i<count;i++)out[i]=p->bars[i];
}
