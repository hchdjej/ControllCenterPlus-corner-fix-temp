#ifndef FLEXMUSIC_LEGACY_DSP_H
#define FLEXMUSIC_LEGACY_DSP_H
#include "FMDSP.h"

// iOS 15/16, FlexMusic arm64 0x30ab0. The mixer computes the display levels
// locally so the client never receives PCM. Only window constants and the
// level envelope are retained from one invocation to the next.
enum { FMMaxBars = 96, FMRingCount = 72, FMMixerWords = (FMMaxBars + FMRingCount) / 8 };
typedef struct {
    uint64_t words[FMMixerWords];  // 72 ring values followed by 0…96 bars
    uint64_t metadata;            // bar count in the high byte, then sequence
} FMLegacyFrame;
typedef struct {
    float window[FMFFTSize];
    // Stages use consecutive spans of 1, 2, 4, ... 256 entries.
    float twiddleReal[FMFFTSize - 1], twiddleImag[FMFFTSize - 1];
    int reverse[FMFFTSize];
    uint8_t start[FMMaxBars + 1][FMMaxBars], end[FMMaxBars + 1][FMMaxBars];
    float barPeak[FMMaxBars], ringPeak[FMRingCount];
    int width;
} FMLegacyDSP;

// AudioBridge arm64 0x4204–0x4224 consumes the first buffer in memory
// order (one plane for planar PCM, all channels for interleaved PCM).
// Preserve that order, but never use padding or read past the frame count.
typedef struct {
    uint32_t buffers, channelsPerBuffer;
} FMMixerLayout;

static inline FMMixerLayout FMMixerOutputLayout(uint32_t channels, bool planar,
                                                uint32_t frameBytes, uint32_t packetBytes) {
    uint32_t stride = planar ? 1 : channels;
    if (!channels || (uint64_t)stride * sizeof(float) != frameBytes || packetBytes != frameBytes)
        return (FMMixerLayout){0};
    return (FMMixerLayout){planar ? channels : 1, stride};
}

static inline size_t FMMixerSampleCount(FMMixerLayout layout, uint32_t frames,
                                         uint32_t buffers, uint32_t channels, uint32_t bytes) {
    if (!buffers || !channels || layout.buffers != buffers || layout.channelsPerBuffer != channels ||
        bytes % sizeof(float)) return 0;
    uint64_t samples = (uint64_t)frames * channels;
    if (samples > bytes / sizeof(float)) samples = bytes / sizeof(float);
    if (samples < 32 || samples % channels) return 0;
    return samples > 8192 ? 8192 : (size_t)samples;
}

// Inspect only samples which would enter this FFT. The first plane stays
// authoritative whenever audible. Silence on one side need not mute stereo.
static inline bool FMHasMixerSignal(const float *samples, size_t count) {
    if (!samples || count < 32 || count > 8192) return false;
    size_t begin = count > FMFFTSize ? count - FMFFTSize : 0;
    for (size_t i = begin; i < count; ++i)
        if (isfinite(samples[i]) && samples[i] != 0.f) return true;
    return false;
}

static inline void FMLegacyPrepare(FMLegacyDSP *dsp) {
    const float tau = 6.28318530717958647692f;
    memset(dsp, 0, sizeof(*dsp));
    for (int i = 0; i < FMFFTSize; ++i) {
        dsp->window[i] = .5f - .5f * cosf(tau * i / 511.f);
        for (int j = 0; j < 9; ++j)
            dsp->reverse[i] |= ((i >> j) & 1) << (8 - j);
    }
    for (int i = 0; i < 9; ++i) {
        float angle = -tau / (float)(2 << i);
        float c = cosf(angle), s = sinf(angle);
        float wr = 1, wi = 0;
        int half = 1 << i;
        // Match the old recurrent phase rounding, but calculate each value
        // once at startup, outside of the real-time render callback.
        for (int k = 0; k < half; ++k) {
            dsp->twiddleReal[half - 1 + k] = wr;
            dsp->twiddleImag[half - 1 + k] = wi;
            float next = fmaf(wr, c, -wi * s);
            wi = fmaf(wr, s, wi * c);
            wr = next;
        }
    }
    // Precompute each possible CC width away from the rendering thread.
    for (int width = 1; width <= FMMaxBars; ++width) {
        for (int i = 0; i < width; ++i) {
            float lo = (powf(22.f, i / (float)width) - 1) / 21.f * 254;
            float hi = (powf(22.f, (i + 1) / (float)width) - 1) / 21.f * 254;
            int a = (int)floorf(lo) + 1;
            int b = (int)ceilf(hi) + 1;
            if (b <= a) b = a + 1;
            dsp->start[width][i] = (uint8_t)a;
            dsp->end[width][i] = (uint8_t)(b > 255 ? 255 : b);
        }
    }
}

static inline void FMLegacyBands(const FMLegacyDSP *dsp, const float *squared, int width,
                                 float *peaks, uint64_t *words) {
    float raw[FMMaxBars], maximum = .0001f;
    for (int i = 0; i < width; ++i) {
        float power = 0, peak = 0;
        int a = dsp->start[width][i], b = dsp->end[width][i];
        for (int bin = a; bin <= b; ++bin) {
            float e=squared[bin];
            power+=e;
            if (e>peak) peak=e;
        }
        float rms = sqrtf(power / (float)(b - a + 1));
        raw[i] = fmaf(rms, .3f, .7f * sqrtf(peak)) * fmaf(3.5f, i / (float)width, 1.f);
        maximum = fmaxf(maximum, raw[i]);
    }
    for (int i = 0; i < width; ++i) {
        float p = peaks[i];
        peaks[i] = raw[i] > p ? raw[i] : fmaf(p, .985f, raw[i] * .015f);
        float norm = fmaxf(.001f, fmaxf(maximum * .12f, peaks[i]));
        float value = powf(fminf(1, raw[i] / norm), 1.35f);
        words[i / 8] |= (uint64_t)FMQuantize(value) << (8 * (i % 8));
    }
}

static inline void FMLegacyUnpack(const FMLegacyFrame *frame, float *ring, float *bars) {
    for (int i = 0; i < FMMaxBars + FMRingCount; ++i) {
        float value = (uint8_t)(frame->words[i / 8] >> (8 * (i % 8))) / 255.f;
        if (i < FMRingCount) ring[i] = value;
        else bars[i - FMRingCount] = value;
    }
}

// Fixed-size radix-2 FFT, zero-padding short blocks on the left. The temporary
// spectrum lives only for this render callback. No allocation, locks, or IPC.
static inline bool FMLegacyAnalyze(FMLegacyDSP *dsp, const float *input, size_t n,
                                   int width, uint64_t sequence, FMLegacyFrame *out) {
    if (!input || !out || !dsp || n < 32 || width < 0 || width > FMMaxBars) return false;
    if (n > FMFFTSize) { input += n - FMFFTSize; n = FMFFTSize; }
    float re[FMFFTSize] = {0}, im[FMFFTSize] = {0};
    bool silent = true;
    for (size_t i = 0; i < n; i++) {
        size_t index = FMFFTSize - n + i;
        float x = input[i];
        if (isfinite(x) && x != 0) {
            re[dsp->reverse[index]] = fminf(1, fmaxf(-1, x)) * dsp->window[index];
            silent = false;
        }
    }
    if (width != dsp->width) {
        dsp->width = width;
        memset(dsp->barPeak, 0, sizeof(dsp->barPeak));
    }
    memset(out, 0, sizeof(*out));
    out->metadata = ((uint64_t)width << 56) | (sequence & FMSequenceMask);
    if (silent) {
        // Keep the exact same envelope decay even without the transform.
        for (int i = 0; i < FMRingCount; ++i) dsp->ringPeak[i] *= .985f;
        for (int i = 0; i < width; ++i) dsp->barPeak[i] *= .985f;
        return true;
    }
    for (int stage = 0; stage < 9; ++stage) {
        const int step = 2 << stage, half = step / 2;
        for (int begin = 0; begin < FMFFTSize; begin += step) {
            for (int k = 0; k < half; ++k) {
                float wr = dsp->twiddleReal[half - 1 + k];
                float wi = dsp->twiddleImag[half - 1 + k];
                int a = begin + k, b = a + half;
                float r = fmaf(re[b], wr, -im[b] * wi);
                float y = fmaf(re[b], wi, im[b] * wr);
                re[b] = re[a] - r;
                im[b] = im[a] - y;
                re[a] += r;
                im[a] += y;
            }
        }
    }
    // Input is clamped to [-1,1] before the 512-point transform. Its
    // components are bounded, so squared magnitudes cannot overflow.
    // Share power bins between both banks and take roots only per band.
    float squared[256];
    for (int i=0;i<256;i++) squared[i]=re[i]*re[i]+im[i]*im[i];
    FMLegacyBands(dsp,squared,FMRingCount,dsp->ringPeak,out->words);
    if (width) FMLegacyBands(dsp,squared,width,dsp->barPeak,out->words+FMRingCount/8);
    return true;
}
#endif
