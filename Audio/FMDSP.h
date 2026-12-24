#ifndef FLEXMUSIC_DSP_H
#define FLEXMUSIC_DSP_H
// Portable reconstruction of the visualizer. No audio frameworks are required for tests.
#include <math.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>

enum { FMLevelCount = 64, FMWordCount = 8, FMFFTSize = 512 };
#define FMSequenceMask UINT64_C(0x00ffffffffffffff)
typedef struct {
    uint64_t words[FMWordCount];
    uint64_t metadata;
} FMProfile;

typedef struct {
    double peaks[FMLevelCount];
    double baseline, lastSample, lastUpdate, lastFFT;
    // A stable stream reuses the same 65 FFT bin boundaries.
    double edgeRate;
    int edgeCount, edges[65];
    bool logEdges;
} FMEnvelope;

static inline double FMUnit(double x) {
    return !(x > 0) || !isfinite(x) ? 0 : (x >= 1 ? 1 : x);
}

static inline uint8_t FMQuantize(double x) {
    return (uint8_t)lround(FMUnit(x) * 255.0);
}

// Each consecutive group of eight levels occupies one notify state, low byte first.
// The high byte of the ninth state is the beat. Zero sequence marks "no frame".
static inline FMProfile FMPack(const double values[FMLevelCount], double beat, uint64_t sequence) {
    FMProfile p = {0};
    for (int i = 0; i < FMLevelCount; i++)
        p.words[i / 8] |= (uint64_t)FMQuantize(values[i]) << (8 * (i % 8));
    p.metadata = ((uint64_t)FMQuantize(beat) << 56) | (sequence & FMSequenceMask);
    return p;
}

static inline float FMUnpack(const FMProfile *p, float values[FMLevelCount]) {
    for (int i = 0; i < FMLevelCount; i++)
        values[i] = (uint8_t)(p->words[i / 8] >> (8 * (i % 8))) / 255.f;
    return (p->metadata >> 56) / 255.f;
}

// FlexMusic arm64 0x30504. A single bar uses the first sample directly.
static inline float FMResample(const float *values, size_t index, size_t count, bool modern) {
    if (index >= count) return 0;
    if (count == 1) return values[0];
    const float x = fminf(63, (float)index * (63.f / (float)(count - 1)));
    const int i = (int)x, j = i < 63 ? i + 1 : i;
    const float v = fmaf(x - i, values[j] - values[i], values[i]);
    return modern ? powf((float)FMUnit(v), 1.45f) : (float)FMUnit(v);
}

// Convert a system FFT (or a row of fallback amplitudes) to 64 ranges.
// Narrow or unknown-bandwidth signals use uniform ranges with at least one sample.
static inline bool FMLogEdges(int *edge, int n, double sampleRate) {
    if (n <= 64 || !(sampleRate > 1000.0) || !isfinite(sampleRate)) return false;
    const double nyquist = sampleRate * 0.5;
    const double upper = fmin(18000.0, 0.98 * nyquist);
    int lo = (int)floor(35.0 / nyquist * (n - 1));
    int hi = (int)ceil(upper / nyquist * (n - 1));
    if (lo < 1) lo = 1;
    if (hi >= n) hi = n - 1;
    if (hi - lo < 64) return false;
    edge[0] = lo;
    for (int k = 1; k < 64; ++k) {
        const double f = pow(upper / 35.0, k / 64.0) * 35.0;
        int next = (int)lround(f / nyquist * (n - 1));
        if (next > hi + k - 64) next = hi + k - 64;
        if (next <= edge[k-1]) next = edge[k-1] + 1;
        edge[k] = next;
    }
    edge[64] = hi + 1;
    return true;
}

// A strict 1/60 threshold drops every short half of a jittering 60 Hz
// stream. Accept a frame up to 1.17 ms early, but still filter 90/120 Hz.
static inline bool FMFrameTooSoon(double last, double now) {
    return last > 0 && now - last < .0155;
}

// FlexMusicRuntime arm64 0x5440–0x6208. Input magnitudes, not PCM.
// A system FFT takes precedence over setAmplitudes: for the following 120 ms.
static inline bool FMAnalyze(FMEnvelope *env, const float *input, size_t count,
                             double sampleRate, bool fft, double now,
                             uint64_t seq, FMProfile *profile) {
    if (!input || count < 2 || !profile || !env || !isfinite(now)) return false;
    if (!fft && env->lastFFT > 0 && now - env->lastFFT <= .12) return false;
    if (env->lastSample > 0 && now - env->lastSample > .8)
        memset(env, 0, sizeof(*env));
    env->lastSample = now;
    if (fft) env->lastFFT = now;
    const double delta = now - env->lastUpdate;
    if (FMFrameTooSoon(env->lastUpdate, now)) return false;
    const double steps = env->lastUpdate > 0 ? fmin(4, fmax(.25, delta * 60)) : 1;
    env->lastUpdate = now;
    const int n = count > FMFFTSize ? FMFFTSize : (int)count;
    if (env->edgeCount != n || env->edgeRate != sampleRate) {
        env->edgeRate = sampleRate;
        env->edgeCount = n;
        env->logEdges = FMLogEdges(env->edges, n, sampleRate);
    }
    const int *edge = env->edges;
    const bool logarithmic = env->logEdges;
    double raw[64], rms[64], levels[64], maximum = 0;
    for (int i = 0; i < 64; ++i) {
        const int a = logarithmic ? edge[i] : i * n / 64;
        int b = logarithmic ? edge[i + 1] : (i + 1) * n / 64;
        if (b <= a) b = a + 1;
        int valid = 0;
        double peak = 0, power = 0;
        for (int j = a; j < b; ++j) {
            double m = fabs((double)input[j]);
            if (!isfinite(m)) continue;
            peak = fmax(peak, m);
            power = fma(m, m, power);
            valid++;
        }
        rms[i] = valid ? sqrt(power / valid) : 0;
        raw[i] = fma(.3, rms[i], .7 * peak) * fma(i / 63., 3.5, 1.);
        maximum = fmax(maximum, raw[i]);
    }
    const double floorLevel = fmax(maximum * .12, 1e-12);
    const double fall = pow(.985, steps);
    for (int i = 0; i < 64; ++i) {
        double old = env->peaks[i];
        env->peaks[i] = old <= 0 || raw[i] > old ? raw[i] : fma(old, fall, raw[i] * (1 - fall));
        levels[i] = pow(FMUnit(raw[i] / fmax(env->peaks[i], floorLevel)), 1.25);
    }
    double low = 0, sum = 0;
    for (int i = 0; i < 24; ++i) {
        const double weight = fma(i / 23., -.55, 1.35);
        low += rms[i] * rms[i] * weight;
        sum += weight;
    }
    const double bass = sqrt(low / sum);
    double target = fmax(bass * 1.1, 1e-9);
    if (env->baseline > 0) {
        if (target > env->baseline)
            target = fma(target - env->baseline, 1 - pow(.9, steps), env->baseline);
        else
            target = fmax(target, env->baseline * pow(.995, steps));
    }
    env->baseline = fmax(target, 1e-9);
    *profile = FMPack(levels, bass / (env->baseline * 1.05) * .62, seq);
    return true;
}
#endif
