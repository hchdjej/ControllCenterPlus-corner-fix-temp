// Build: cc -O3 -std=c11 Tests/AudioDSP.c -lm -o audio-test
// Run: ./audio-test                 (1 million 64-band profiles)
//      ./audio-test --billion       (1 billion scalar band comparisons)
#include "../Audio/FMDisplayDSP.h"
#include "../Audio/FMLegacyDSP.h"
#include "../Audio/FMEnergy.h"
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#define CHECK(x) do { if (!(x)) { fprintf(stderr, "Line %d: %s\n", __LINE__, #x); exit(1); } } while (0)

static uint64_t seed = UINT64_C(0x0cd71f7ac1424be5);
static uint32_t nextWord(void) {
    seed ^= seed >> 12;
    seed ^= seed << 25;
    seed ^= seed >> 27;
    return (uint32_t)((seed * UINT64_C(2685821657736338717)) >> 32);
}

static void checkSignal(void) {
    FMEnvelope env = {0};
    FMProfile p = {0};
    float fft[1024] = {0}, levels[64], ring[72], bars[96], shape[96];
    CHECK(!FMAnalyze(&env, fft, 1, 48000, true, 20, 1, &p));
    CHECK(!FMAnalyze(&env, NULL, 120, 0, false, 20, 1, &p));
    CHECK(FMAnalyze(&env, fft, 1024, 44100, true, 20, 1, &p));
    CHECK(FMUnpack(&p, levels) == 0);
    for (int i = 0; i < 64; ++i) CHECK(levels[i] == 0);
    CHECK(!FMAnalyze(&env, fft, 512, 44100, true, 20.001, 2, &p));
    CHECK(!FMAnalyze(&env, fft, 8, 0, false, 20.080, 3, &p));
    fft[0] = .4; fft[1] = .1;
    CHECK(FMAnalyze(&env, fft, 2, 0, false, 20.130, 4, &p));
    CHECK(FMUnpack(&p, levels) > .5f);
    CHECK(levels[0] == 1);
    fft[0] = INFINITY; fft[1] = NAN;
    CHECK(FMAnalyze(&env, fft, 2, 0, false, 21.3, 5, &p));
    CHECK(FMUnpack(&p, levels) == 0);
    for (int i = 0; i < 64; ++i) CHECK(levels[i] == 0);
    const double rates[] = {0, 999, 1001, 8000, 44100, 48000, 96000, 192000, INFINITY, NAN};
    for (int n = 2; n <= 512; ++n) {
        for (int j = 0; j < 10; ++j) {
            int e[65];
            if (FMLogEdges(e, n, rates[j])) {
                CHECK(e[0] > 0 && e[64] <= n);
                for (int k = 0; k < 64; ++k) CHECK(e[k] < e[k + 1]);
            }
            for (int i = 0; i < n; ++i) fft[i] = (int32_t)nextWord() / 2147483648.f;
            CHECK(FMAnalyze(&env, fft, n, rates[j], true, 25 + n + .021 * j, n, &p));
            float beat = FMUnpack(&p, levels);
            CHECK(beat >= 0 && beat <= 1);
            for (int i = 0; i < 96; ++i) bars[i] = FMResample(levels, i, 96, true);
            for (int i = 0; i < 72; ++i) ring[i] = FMResample(levels, i, 72, true);
            FMBarShape(bars, shape, 96);
            for (int i = 0; i < 96; ++i) CHECK(shape[i] >= 0 && shape[i] <= 1.000001);
            FMRingShape(ring, shape);
            for (int i = 0; i < 72; ++i) CHECK(shape[i] >= 0 && shape[i] <= 1.000001);
        }
    }
    CHECK(FMResample(levels, 0, 1, true) == levels[0]);
    CHECK(FMResample(levels, 0, 0, true) == 0);
    for (int n = 1; n <= 96; ++n) {
        FMBarShape(bars, shape, (size_t)n);
        for (int i = 0; i < n; ++i) CHECK(shape[i] >= 0 && shape[i] <= 1.000001);
    }
    FMLegacyDSP dsp;
    FMLegacyFrame legacy;
    float legacyRing[72], legacyBars[96];
    FMLegacyPrepare(&dsp);
    memset(fft, 0, sizeof(fft));
    CHECK(!FMLegacyAnalyze(&dsp, fft, 31, 64, 1, &legacy));
    CHECK(FMLegacyAnalyze(&dsp, fft, 204, 64, 2, &legacy));
    CHECK(!FMLegacyAnalyze(&dsp, fft, 204, 97, 3, &legacy));
    CHECK(!FMLegacyAnalyze(&dsp, fft, 204, -1, 4, &legacy));
    FMLegacyUnpack(&legacy, legacyRing, legacyBars);
    for (int i = 0; i < 96; ++i) CHECK(legacyBars[i] == 0);
    for (int i = 0; i < 72; ++i) CHECK(legacyRing[i] == 0);
    for (int tone = 2; tone <= 254; ++tone) {
        memset(dsp.barPeak, 0, sizeof(dsp.barPeak));
        memset(dsp.ringPeak, 0, sizeof(dsp.ringPeak));
        for (int i = 0; i < 1024; ++i)
            fft[i] = (float)sin(6.283185307179586 * tone * i / 512.);
        int width = tone % 97;
        CHECK(FMLegacyAnalyze(&dsp, fft, 1024, width, tone, &legacy));
        CHECK((legacy.metadata >> 56) == (uint64_t)width);
        CHECK((legacy.metadata & FMSequenceMask) == (uint64_t)tone);
        FMLegacyUnpack(&legacy, legacyRing, legacyBars);
        bool bar = width == 0, ringHit = false;
        for (int i = 0; i < width; ++i) {
            if (dsp.start[width][i] <= tone && tone <= dsp.end[width][i] && legacyBars[i] > .99f) bar = true;
        }
        for (int i = width; i < 96; ++i) CHECK(legacyBars[i] == 0);
        for (int i = 0; i < 72; ++i) {
            if (dsp.start[72][i] <= tone && tone <= dsp.end[72][i] && legacyRing[i] > .99f) ringHit = true;
        }
        CHECK(bar && ringHit);
    }
    puts("PASS envelope timing, silence, invalid inputs, 5110 FFT/rate pairs, bar/ring shaping, 253 legacy tone bins");
}

static void checkProfiles(uint64_t total) {
    uint64_t digest = 0;
    for (uint64_t s = 1; s <= total; ++s) {
        double levels[64];
        uint8_t expected[64];
        for (int i = 0; i < 64; ++i) {
            int v = (int)(nextWord() & 0x1ffff) - 32768; // -0.5 through ~1.5
            levels[i] = v / 65536.;
            // Integer-only oracle, independent of floating point rounding.
            expected[i] = v <= 0 ? 0 : v >= 65536 ? 255 : (uint8_t)((v * 255 + 32768) >> 16);
        }
        const uint8_t beat = nextWord() & 255;
        FMProfile p = FMPack(levels, beat / 255., s);
        CHECK(p.metadata == (s | ((uint64_t)beat << 56)));
        float decoded[64];
        CHECK(FMUnpack(&p, decoded) == beat / 255.f);
        for (int i = 0; i < 64; ++i) {
            CHECK((uint8_t)(p.words[i / 8] >> ((i % 8) * 8)) == expected[i]);
            CHECK(decoded[i] == expected[i] / 255.f);
        }
        digest ^= p.words[s & 7] ^ p.metadata;
    }
    printf("PASS %" PRIu64 " profiles, %" PRIu64 " levels, checksum %016" PRIx64 "\n",
           total, total * 64, digest);
}

static void checkStreaming(void) {
    float samples[FMFFTSize];
    for (int i=0;i<FMFFTSize;i++) samples[i]=(float)sin(.3*i);
    FMEnvelope cached={0}, uncached={0};
    FMProfile a={0},b={0};
    unsigned accepted=0;
    for (int i=0;i<3600;i++) {
        // Alternate 15.67/17.67 ms. The strict previous cutoff lost every
        // shorter frame. A duplicate 120 Hz callback must still be throttled.
        double now=10 + i/60.0 + (i%2?.001:0);
        double hz=(i/300)%2 ? 48000 : 44100;
        int size=(i/750)%2 ? 256 : 512;
        uncached.edgeCount=0;
        samples[i%size]=(float)cos(.7*i);
        if (FMAnalyze(&cached,samples,size,hz,true,now,i+1,&a)) accepted++;
        CHECK(FMAnalyze(&uncached,samples,size,hz,true,now,i+1,&b));
        CHECK(!memcmp(&a,&b,sizeof(a)));
        CHECK(!FMAnalyze(&cached,samples,size,hz,true,now+.008,i+1,&a));
        CHECK(!FMAnalyze(&uncached,samples,size,hz,true,now+.008,i+1,&b));
    }
    CHECK(accepted==3600);
    FMLegacyDSP dsp;
    FMLegacyFrame frame;
    FMLegacyPrepare(&dsp);
    CHECK(FMLegacyAnalyze(&dsp,samples,FMFFTSize,FMMaxBars,1,&frame));
    float ring[FMRingCount],bars[FMMaxBars];
    memcpy(ring,dsp.ringPeak,sizeof(ring));
    memcpy(bars,dsp.barPeak,sizeof(bars));
    memset(samples,0,sizeof(samples));
    samples[3]=NAN; samples[4]=INFINITY;
    CHECK(FMLegacyAnalyze(&dsp,samples,FMFFTSize,FMMaxBars,2,&frame));
    for (int i=0;i<FMMixerWords;i++) CHECK(!frame.words[i]);
    for (int i=0;i<FMRingCount;i++) CHECK(dsp.ringPeak[i]==ring[i]*.985f);
    for (int i=0;i<FMMaxBars;i++) CHECK(dsp.barPeak[i]==bars[i]*.985f);
    CHECK(FMLegacyAnalyze(&dsp,samples,FMFFTSize,1,3,&frame));
    for (int i=0;i<FMMaxBars;i++) CHECK(!dsp.barPeak[i]);
    puts("PASS 3600 jittered 60 Hz frames, duplicate rejection, FFT cache, silence decay and resize");
}

static void checkLayouts(void) {
    FMMixerLayout stereo = FMMixerOutputLayout(2, false, 8, 8);
    FMMixerLayout planes = FMMixerOutputLayout(2, true, 4, 4);
    CHECK(FMMixerSampleCount(stereo, 16, 1, 2, 128) == 32);
    CHECK(FMMixerSampleCount(stereo, 15, 1, 2, 128) == 0);
    CHECK(FMMixerSampleCount(stereo, 256, 1, 2, 2048) == 512);
    CHECK(FMMixerSampleCount(planes, 256, 2, 1, 1024) == 256);
    CHECK(FMMixerSampleCount(planes, 512, 2, 1, 1024) == 256);
    CHECK(FMMixerSampleCount(stereo, 256, 1, 2, 4096) == 512);
    CHECK(FMMixerSampleCount(stereo, UINT32_MAX, 1, 2, 65536) == 8192);
    CHECK(!FMMixerSampleCount(planes, 256, 1, 2, 2048));
    CHECK(!FMMixerSampleCount(stereo, 256, 2, 1, 1024));
    CHECK(!FMMixerSampleCount(stereo, 256, 1, 2, 1026));
    CHECK(!FMMixerSampleCount(stereo, 256, 1, 2, 1028));
    CHECK(!FMMixerSampleCount((FMMixerLayout){0}, 256, 0, 0, 1024));
    CHECK(!FMMixerOutputLayout(0, false, 0, 0).buffers);
    CHECK(!FMMixerOutputLayout(2, true, 8, 8).buffers);
    CHECK(!FMMixerOutputLayout(2, false, 4, 4).buffers);
    CHECK(!FMMixerOutputLayout(2, false, 8, 4).buffers);
    CHECK(!FMMixerOutputLayout(UINT32_MAX, false, UINT32_MAX-3, UINT32_MAX-3).buffers);

    // Keep original interleaved sample order. A tone only in the latter half
    // would be lost if the mixer mistook the stereo frame count for floats.
    float data[512] = {0};
    for (int i = 256; i < 512; ++i) data[i] = sinf(i * .25f);
    FMLegacyDSP dsp;
    FMLegacyFrame out;
    FMLegacyPrepare(&dsp);
    size_t n = FMMixerSampleCount(stereo, 256, 1, 2, sizeof(data));
    CHECK(FMLegacyAnalyze(&dsp, data, n, 24, 1, &out));
    bool hit = false;
    for (int i = 0; i < FMRingCount / 8; ++i) hit |= out.words[i] != 0;
    CHECK(hit);
    puts("PASS planar and interleaved mixer layouts, invalid sizes, overflow and stereo tone");
}

static void checkDiscovery(void) {
    FMAnalyzerProbe probe = {0};
    CHECK(!FMAnalyzerProbeDue(&probe, 1000, false));
    CHECK(!FMAnalyzerProbeDue(&probe, 1379, false));
    CHECK(FMAnalyzerProbeDue(&probe, 1380, false));
    CHECK(!FMAnalyzerProbeDue(&probe, 1729, false));
    CHECK(FMAnalyzerProbeDue(&probe, 1730, false));
    CHECK(!FMAnalyzerProbeDue(&probe, 2429, false));
    CHECK(FMAnalyzerProbeDue(&probe, 2430, false));
    CHECK(!FMAnalyzerProbeDue(&probe, 3829, false));
    CHECK(FMAnalyzerProbeDue(&probe, 3830, false));
    CHECK(!FMAnalyzerProbeDue(&probe, 60000, false));

    for (int attach = 0; attach <= 5000; ++attach) {
        // Demand heartbeat and watchdog are independent. A delayed view
        // may be discovered after the first search, never started twice.
        probe = (FMAnalyzerProbe){0};
        int starts = 0;
        for (int ms = 0; ms < 10000; ms += 50) {
            if (ms % 350 && ms % 350 != 50) continue;
            if (FMAnalyzerProbeDue(&probe, 1000 + ms, false) && ms >= attach) {
                ++starts;
                probe.finished = true;
            }
        }
        CHECK(probe.searches <= 4);
        CHECK(starts == (attach <= 2850 ? 1 : 0));
    }
    probe = (FMAnalyzerProbe){0};
    CHECK(!FMAnalyzerProbeDue(&probe, 1000, false));
    CHECK(!FMAnalyzerProbeDue(&probe, 1400, true));
    CHECK(!FMAnalyzerProbeDue(&probe, 10000, false));
    CHECK(!probe.searches);
    puts("PASS 5001 delayed analyzer arrivals, discovery budget, active stream and session reset");
}

int main(int argc, char **argv) {
    if (argc > 2 || (argc == 2 && strcmp(argv[1], "--billion"))) {
        fprintf(stderr, "Usage: %s [--billion]\n", argv[0]);
        return 2;
    }
    checkSignal();
    checkStreaming();
    checkLayouts();
    checkDiscovery();
    checkProfiles(argc > 1 ? UINT64_C(15625000) : UINT64_C(1000000));
    return 0;
}
