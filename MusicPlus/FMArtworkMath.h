#pragma once
#include <math.h>
#include <stdint.h>

// The three original consumers downsample differently. The visualizer also
// promotes its single-precision constants to double before accumulating.
typedef enum {
    FMTextTint = 18,
    FMProgressTint = 20,
    FMSpectrumTint = 24
} FMTintKind;

typedef struct { double r, g, b, weight; } FMWeightedRGB;

static inline FMWeightedRGB FMArtworkSum(const uint8_t pixels[][4], FMTintKind kind) {
    int isText = kind == FMTextTint, visualizer = kind == FMSpectrumTint;
    const double alphaMin = isText ? .12 : (visualizer ? .1f : .1);
    const double epsilon = isText ? .001 : (visualizer ? .0001f : .0001);
    const double satBase = isText ? .22 : (visualizer ? .2f : .2);
    const double satSlope = isText ? .88 : (visualizer ? .9f : .9);
    const double valueBase = visualizer ? .35f : .35;
    const double valueSlope = isText ? .8 : (visualizer ? .85f : .85);
    FMWeightedRGB color = {0};
    for (unsigned i = 0; i < (unsigned)kind * kind; ++i) {
        double a = pixels[i][3] / 255.;
        if (a < alphaMin) continue;
        double r = pixels[i][0] / 255., g = pixels[i][1] / 255., b = pixels[i][2] / 255.;
        double hi = fmax(r, fmax(g, b)), lo = fmin(r, fmin(g, b));
        double sat = hi > epsilon ? (hi - lo) / hi : 0;
        double w = (a * fma(sat, satSlope, satBase)) * fma(hi, valueSlope, valueBase);
        color.r = fma(r, w, color.r);
        color.g = fma(g, w, color.g);
        color.b = fma(b, w, color.b);
        color.weight += w;
    }
    return color;
}

static inline void FMBoostTint(FMTintKind kind, double *sat, double *brightness) {
    switch (kind) {
        case FMTextTint:      // 0x3ccf4
            *sat = fmax(.36, fmin(.92, fma(*sat, 1.14, .04)));
            *brightness = fmax(.70, fmin(.98, fma(*brightness, 1.06, .03)));
            break;
        case FMProgressTint:  // 0x17a74
            *sat = fmax(.38, fmin(.95, fma(*sat, 1.18, .05)));
            *brightness = fmax(.72, fmin(.98, fma(*brightness, 1.06, .04)));
            break;
        case FMSpectrumTint:  // 0x2f988
            *sat = fmax(.42f, fmin(.95f, fma(*sat, 1.18f, .05f)));
            *brightness = fmax(.70f, fmin(.98f, fma(*brightness, 1.06f, .04f)));
            break;
    }
}
