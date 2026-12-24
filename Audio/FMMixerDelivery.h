#pragma once
#include "FMLevelBus.h"
#include "FMSignalReport.h"
#include <stdatomic.h>

// Each stage is sticky until the next real demand. A reader can tell
// "no callback" from an incompatible format or an IPC delivery failure.
_Static_assert(ATOMIC_INT_LOCK_FREE == 2, "meter diagnostics must be lock free");
static atomic_uint fmProgress;
static inline void FMAdvance(unsigned next) {
    unsigned previous = atomic_load_explicit(&fmProgress, memory_order_relaxed);
    if (next > previous)
        atomic_compare_exchange_strong_explicit(&fmProgress, &previous, next,
                                                 memory_order_relaxed, memory_order_relaxed);
}
static inline void FMStartMeter(void) {
    atomic_store_explicit(&fmProgress,FMMixerWaiting,memory_order_relaxed);
}
// Called only on the publisher queue. Never run IPC on the audio thread.
static inline void FMReportMeter(uint64_t now) {
    static int token = -1;
    static uint64_t last;
    static unsigned previous;
    unsigned stage = atomic_load_explicit(&fmProgress,memory_order_relaxed);
    if (stage == previous && FMWithin(now,last,249)) return;
    last = now;
    previous = stage;
    FMWriteStatus(&token, FMStageName, FMEncodeReport(now,(enum FMSignalState)stage));
}

// PCM packet metadata may be unspecified. Never accept an explicit conflict
// between channel count, stride and packet size. The caller verifies Float32.
static inline FMMixerLayout FMPCMLayout(uint32_t channels, bool planar, uint32_t frameBytes,
                                        uint32_t perPacket, uint32_t packetBytes) {
    uint64_t stride = (uint64_t)(planar ? 1 : channels)*sizeof(float);
    if (!channels || stride > UINT32_MAX || (frameBytes && frameBytes != stride)) return (FMMixerLayout){0};
    if (packetBytes && (uint64_t)(perPacket ? perPacket : 1)*stride != packetBytes)
        return (FMMixerLayout){0};
    return FMMixerOutputLayout(channels,planar,(uint32_t)stride,(uint32_t)stride);
}

// Original mcmx compatibility case only: format query unavailable, never
// for an explicitly unsupported stream. Require exact 4-byte sample geometry
// with no padding. Validate the complete FFT window before interpreting it.
// Unknown or implausible data must not trigger any animation.
static inline size_t FMExactWindow(const void *data,uint32_t frames,uint32_t buffers,
                                   uint32_t channels,uint32_t bytes) {
    if (!data || (uintptr_t)data % _Alignof(float) || !frames || !buffers || buffers>8 ||
        !channels || channels>8 || (buffers>1 && channels!=1) ||
        (uint64_t)frames*channels*sizeof(float) != bytes) return 0;
    size_t n = bytes/sizeof(float);
    if (n<32 || n>8192) return 0;
    bool plausible = false;
    for (size_t i = n>FMFFTSize ? n-FMFFTSize : 0; i<n; ++i) {
        float x;
        memcpy(&x,(const unsigned char *)data+i*sizeof(x),sizeof(x));
        if (!isfinite(x) || fabsf(x)>2.f) return 0;
        if (fabsf(x)>=.000001f) plausible = true;
    }
    return plausible ? n : 0;
}
static inline size_t FMPlaneCount(FMMixerLayout fmt, const void *data, uint32_t frames,
                                   uint32_t buffers, uint32_t channels, uint32_t bytes) {
    if (!data || (uintptr_t)data%_Alignof(float)) return 0;
    if (fmt.buffers==UINT32_MAX) return FMExactWindow(data,frames,buffers,channels,bytes);
    return FMMixerSampleCount(fmt,frames,buffers,channels,bytes);
}
// A valid 72-band frame can still be delivered when a bar-only slot is
// unavailable. Zero-width frames contain measured bands, not synthetic bars.
static inline bool CCPMDeliverChecked(const FMLevelBus *bus,const FMLegacyFrame *frame,bool *partial) {
    *partial=false;
    if (FMPublish(bus,frame->words,frame->metadata)) return true;
    *partial=true;
    int width=(int)(frame->metadata >> 56);
    return width>0 && width<=FMMaxBars && bus->capacity==FMMixerWords &&
           FMPublish(bus,frame->words,frame->metadata & FMSequenceMask);
}

static inline bool FMDeliver(const FMLevelBus *bus,const FMLegacyFrame *frame) {
    bool partial;
    return CCPMDeliverChecked(bus,frame,&partial);
}
