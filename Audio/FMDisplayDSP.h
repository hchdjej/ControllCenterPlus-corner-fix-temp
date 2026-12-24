#ifndef FLEXMUSIC_DISPLAY_DSP_H
#define FLEXMUSIC_DISPLAY_DSP_H
#include "FMDSP.h"

// FlexMusic arm64 0x30594. Bass in the center with tapered mirrored treble.
static inline void FMBarShape(const float *input, float *output, size_t n) {
    if (!n || n > 96) return;
    if (n == 1) { output[0] = input[0]; return; }
    float mirrored[96];
    float center = (float)(n / 2);
    for (size_t i = 0; i < n; ++i) {
        float d = fabsf(i - center) / center;
        size_t j = (size_t)(d * (n - 1));
        mirrored[i] = input[j] * (1 - d * .5f);
    }
    for (size_t i = 0; i < n; ++i) {
        float l = mirrored[i ? i - 1 : i], r = mirrored[i + 1 < n ? i + 1 : i];
        output[i] = fmaf(r, .15f, fmaf(l, .15f, mirrored[i] * .70f));
    }
}

static inline float FMLerp72(const float *s, float x) {
    int k = (int)x;
    return fmaf(s[k], 1 - (x - k), s[k + 1] * (x - k));
}

// FlexMusic arm64 0x343a4. Two opposing lobes, a second moving frequency range,
// and a three-point wraparound filter to keep the seam continuous.
static inline void FMRingShape(const float *input, float *output) {
    float tmp[72];
    for (int i = 0; i < 72; ++i) {
        float t = i / 72.f;
        float phase = 2 * t - truncf(2 * t);
        float x = fmaf(1 - fabsf(2 * phase - 1), .705f, .055f) * 71.f;
        float y = (fmodf(fmaf(t, .47f, .11f), .52f) + .08f) * 71.f;
        float a = FMLerp72(input, x), b = FMLerp72(input, y);
        int k = (int)x;
        float peak = fmaxf(a, fmaxf(input[k - 1], input[k + 2]));
        tmp[i] = (float)FMUnit(fmaxf(fmaf(peak, .08f, fmaf(a, .72f, b * .20f)), b * .16f));
    }
    // The lobes above sample only a subset of the spectrum. Preserve a
    // low-weight full-range trace so a bass-only or treble-only frame can
    // still animate the ring. All-zero input stays exactly zero.
    for (int i=0;i<72;i++) {
        float edge=fmaxf(input[i],fmaxf(input[(i+71)%72],input[(i+1)%72])*.65f);
        tmp[i]=fmaxf(tmp[i],edge*.65f);
    }
    for (int i = 0; i < 72; ++i)
        output[i] = fmaf(tmp[(i + 1) % 72], .08f, fmaf(tmp[(i + 71) % 72], .08f, tmp[i] * .84f));
}
#endif
