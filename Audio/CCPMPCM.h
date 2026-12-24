#pragma once
#include <math.h>
#include <stdbool.h>
#include <stdint.h>
#include <string.h>
#include "FMLegacyDSP.h"
#include "FMEnergy.h"
enum CCPMEncoding { CCPMFloat, CCPMSigned16, CCPMSigned32, CCPMFixed824 };

// Convert at most the last 512 frames. A single channel is used for the
// FFT, so antiphase stereo cannot cancel and interleaving cannot alter pitch.
// Validate the complete frame geometry before accessing even one byte.
static inline size_t CCPMWindow(const void *data,uint32_t frames,uint32_t bytes,
                                 uint32_t channels,enum CCPMEncoding encoding,float *out) {
    if (!data || !out || frames<32 || !channels || channels>8) return 0;
    uint32_t width=encoding==CCPMSigned16?2:4, stride=width*channels;
    if (bytes%stride || (uint64_t)frames*stride>bytes) return 0;
    uint32_t n=frames>FMFFTSize?FMFFTSize:frames;
    const unsigned char *base=(const unsigned char *)data+(frames-n)*stride;
    double best=-1;
    float window[FMFFTSize];
    for (uint32_t ch=0;ch<channels;ch++) {
        double power=0,sum=0;
        for(uint32_t i=0;i<n;i++) {
            const unsigned char *p=base+stride*i+width*ch;
            float v;
            if (encoding==CCPMFloat) {
                memcpy(&v,p,4);
                if (!isfinite(v)) { power=-1;break; }
            } else if (encoding==CCPMSigned16) {
                int16_t s;memcpy(&s,p,2);v=(float)s*(1.f/32768.f);
            } else {
                int32_t s;memcpy(&s,p,4);
                v=(float)s*(encoding==CCPMFixed824?1.f/16777216.f:1.f/2147483648.f);
            }
            window[i]=v;
            power+=(double)v*v;sum+=v;
        }
        // Compare AC energy. A large constant offset is not music.
        if (power>=0) power=fmax(0.,power-sum*(sum/n));
        if (power>best) { memcpy(out,window,n*sizeof(float));best=power; }
    }
    return best<0?0:n;
}

// The loudest AC plane wins, independently of whether it is planar or packed.
// A constant plane or denormal noise must never steal another plane's slot.
// The threshold is below one 16-bit quantization step.
static inline double CCPMPlanePower(const float *p,size_t n) {
    if (!p || n<32 || n>FMFFTSize) return -1;
    double sum=0,energy=0;
    for (size_t i=0;i<n;i++) {
        float v=p[i];
        if (!isfinite(v)) return -1;
        sum+=v;
        energy+=(double)v*v;
    }
    double variance=(energy-sum*(sum/n))/n;
    return variance>1.e-12 ? variance : 0;
}
// Weak or silent secondary mixers can report first. Allow the first stronger
// window to replace them within the same interval. Limit actual silence to 8 Hz.
static inline bool CCPMOfferWindow(uint64_t now,uint64_t last,uint64_t strong,
                                    uint64_t quiet,double power,bool paced) {
    if (!(power>=0) || !FMShouldAnalyzeMixer(strong,now,paced)) return false;
    if (power==0) return (!quiet || (now>=quiet && now-quiet>=125)) &&
                              (!last || (now>=last && now-last>=60));
    return power>=1.e-8 || FMShouldAnalyzeMixer(last,now,paced) || last==quiet;
}
