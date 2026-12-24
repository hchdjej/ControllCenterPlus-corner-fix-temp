#pragma once
#include <stdbool.h>
#include <stdint.h>
#include <notify.h>
#include <time.h>

// Compact diagnostic flags, never a title, bundle, level array or sample.
// Only the reader queue writes the summary. Settings reads it on demand.
enum FMSignalState {
    FMNoTest, FMReading, FMNoReply, FMNoFrames, FMDropped, FMSilent,
    FMRingOnly, FMHealthy, FMRecovered, FMChannelError,
    FMMixerWaiting, FMMixerCallback, FMMixerOutput, FMMixerMatched,
    FMMixerFormat, FMMixerLevel, FMMixerWriteError, FMMixerWritten,
    FMMixerMissing, FMMixerNoHandler, FMWaveformLive, FMTaggedTempo,
    FMLocalWaveLive, FMLocalPending, FMUnavailable, FMWaveformStatic
};
typedef struct {
    uint64_t start, last, audible, bars;
    bool recovered;
} FMSignalSummary;

static inline void FMObserveSignal(FMSignalSummary *s, uint64_t stamp, bool audible, bool bars) {
    if (stamp < s->start || stamp <= s->last) return;
    if (s->last && stamp - s->last > 800) s->recovered = true;
    s->last = stamp;
    if (audible) s->audible = stamp;
    if (bars) s->bars = stamp;
}

static inline bool FMWithin(uint64_t now, uint64_t when, uint64_t limit) {
    return when && now >= when && now - when <= limit;
}
static inline enum FMSignalState FMSignalResult(const FMSignalSummary *s, uint64_t now,
                                                bool needBars, bool ack) {
    if (!s->start || now < s->start) return FMNoTest;
    if (!s->last) {
        if (now - s->start < 1000) return FMReading;
        return ack ? FMNoFrames : FMNoReply;
    }
    if (!FMWithin(now, s->last, 800)) return FMDropped;
    if (needBars && !FMWithin(now, s->bars, 800)) return FMRingOnly;
    if (!FMWithin(now, s->audible, 800)) return FMSilent;
    return s->recovered ? FMRecovered : FMHealthy;
}
static inline uint64_t FMEncodeReport(uint64_t now, enum FMSignalState state) {
    return (now << 8) | (uint64_t)state;
}
static inline enum FMSignalState FMDecodeReport(uint64_t now, uint64_t word) {
    unsigned value = (unsigned)(word & 255);
    return value <= FMWaveformStatic && FMWithin(now, word >> 8, 300000) ?
        (enum FMSignalState)value : FMNoTest;
}
// Separate from the legacy numeric demand. A previous producer must
// still be able to decode a request from a newly upgraded SpringBoard.
#define FMCaptureHint78 "com.saoqiang.controllcenter.album.mrui.capture.v78"
#define FMReportName "com.saoqiang.controllcenter.album.display.status.v64"
#define FMCaptureReportName "com.saoqiang.controllcenter.album.capture.status.v76"
#define FMStageName "com.saoqiang.controllcenter.album.mixer.stage.r6"
static inline enum FMSignalState FMStageResult(uint64_t word, uint64_t now, uint64_t opened) {
    enum FMSignalState s = FMDecodeReport(now,word);
    if ((word >> 8) < opened || !FMWithin(now,word >> 8,1600) ||
        s<FMMixerWaiting || s>FMMixerNoHandler) return FMMixerMissing;
    return s;
}
static inline const char *FMAckName(bool mixer) {
    return mixer ? "com.saoqiang.controllcenter.album.mixer.reply.r5" : "com.saoqiang.controllcenter.album.mrui.reply.r5";
}
static inline bool FMEnsureStatus(int *token, const char *key) {
    if (*token >= 0) return true;
    int handle = -1;
    if (notify_register_check(key, &handle) != NOTIFY_STATUS_OK) return false;
    *token = handle;
    return true;
}
static inline void FMWriteStatus(int *token, const char *key, uint64_t word) {
    if (FMEnsureStatus(token, key) && notify_set_state(*token, word) != NOTIFY_STATUS_OK) {
        notify_cancel(*token);
        *token = -1;
    }
}
// Producer control queues only. No notify calls from a mixer/FFT callback.
static inline void FMAcknowledge(bool mixer, uint64_t now) {
    static int token = -1;
    static uint64_t previous;
    if (FMWithin(now, previous, 249)) return;
    previous = now;
    FMWriteStatus(&token, FMAckName(mixer), now);
}
