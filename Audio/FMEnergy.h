#pragma once
#include <stdbool.h>
#include <stdint.h>
#include "CCPMPace80.h"

// Read process state on the control queue, never from a real-time callback.
// No timer or extra heartbeat is needed. Check at most once per second while
// demand stays active. Each audio component has one serial demand queue.
#ifdef __OBJC__
#import <Foundation/Foundation.h>
static inline bool FMConservePower(void) {
    NSProcessInfo *info = NSProcessInfo.processInfo;
    return info.lowPowerModeEnabled || info.thermalState >= NSProcessInfoThermalStateSerious;
}
static inline bool FMCheckAudioPower(uint64_t now, bool wasActive, bool previous) {
    static uint64_t checked;
    if (wasActive && checked && now - checked < 1000) return previous;
    checked = now;
    return FMConservePower();
}
#endif

// A little headroom around 16.67 / 33.33 ms avoids skipping a complete
// display interval due to timestamp rounding or callback jitter.
static inline bool FMShouldAnalyzeMixer(uint64_t previous, uint64_t now, bool constrained) {
    return !previous || (now >= previous && now - previous >= (constrained ? 31u : 16u));
}

static inline bool FMDeferForPower(double previous, double now, bool constrained) {
    return constrained && previous > 0 && now - previous < .031;
}

// A Now Playing view can attach after the first Control Center heartbeat.
// Retry discovery on existing demand ticks only. Once the system is active
// or a reversible start has been attempted, never start again this session.
typedef struct {
    uint64_t next;
    unsigned searches;
    bool finished;
} FMAnalyzerProbe;

static inline bool FMAnalyzerProbeDue(FMAnalyzerProbe *probe, uint64_t now, bool received) {
    if (received) probe->finished = true;
    if (probe->finished || probe->searches >= 4) return false;
    if (!probe->next) probe->next = now + 380;
    if (now < probe->next) return false;
    probe->next = now + (350u << probe->searches);
    ++probe->searches;
    return true;
}

// The initial scan has the original four-attempt budget. Only a new frame
// rearms it. Keeping the same old timestamp cannot trigger another cycle.
typedef struct {
    FMAnalyzerProbe probe;
    uint64_t accepted;
} FMStreamWatch;

static inline bool FMStreamProbeDue(FMStreamWatch *watch, uint64_t now, uint64_t last) {
    if (last && last > watch->accepted) {
        watch->accepted = last;
        watch->probe = (FMAnalyzerProbe){0};
    }
    if (watch->accepted) {
        if (now <= watch->accepted || now - watch->accepted <= 800) return false;
        if (!watch->probe.next) watch->probe.next = now;
    }
    return FMAnalyzerProbeDue(&watch->probe, now, false);
}

// Only explicit analysis requests own this deadline. Never
// stop an analyzer that was running independently when demand began.
static inline bool CCPMAnalyzerExpired(uint64_t started,uint64_t received,uint64_t now) {
    uint64_t latest=received>started?received:started;
    return started && now>=latest && now-latest>=2000;
}


// Reuse existing visible-demand ticks, never spin a second timer. The first
// four discovery passes cover attachment. Thereafter, do a SINGLE sparse
// pass, not the whole burst, when a route takes longer to come back.
typedef struct {
    FMStreamWatch stream;
    uint64_t lastSearch;
    unsigned cooldown;
} CCPMDiscovery;
static inline bool CCPMDiscoveryDue(CCPMDiscovery *d,uint64_t now,uint64_t received,bool changed) {
    bool current=received && (now<received || now-received<=800);
    if (changed && !current) *d=(CCPMDiscovery){0};
    if (received && received>d->stream.accepted) d->cooldown=0;
    bool due=FMStreamProbeDue(&d->stream,now,received);
    if (!due && !current && d->stream.probe.searches>=4 && now>=d->lastSearch &&
        now-d->lastSearch>=(6000ULL<<d->cooldown)) {
        if (d->cooldown<3) ++d->cooldown;
        due=true;
    }
    if (due) d->lastSearch=now;
    return due;
}

// Called on the existing, backoff-controlled discovery passes only.
// A running flag by itself must not permanently suppress recovery.
static inline bool CCPMAllowOwnWave(uint64_t *waiting,uint64_t now,uint64_t last,bool running) {
    if (last && (now<last || now-last<=800)) { *waiting=0;return false; }
    if (!running) { *waiting=0;return true; }
    if (!*waiting || now<*waiting) *waiting=now;
    return now-*waiting>=1200;
}


// An active recording can outlive the Now Playing UI. Act on its first
// missing heartbeat after real activity. Keep the regular sparse backoff
// for unsupported routes. No extra scanning or timers while frames arrive.
static inline bool CCPMDiscoveryDue78(CCPMDiscovery *d,uint64_t now,uint64_t stamp,
                                       bool transition,bool captured) {
    if (captured && stamp && now>=stamp && now-stamp>=250 &&
        now-stamp<=800 && d->lastSearch<stamp) {
        *d=(CCPMDiscovery){.lastSearch=now,.stream={.accepted=stamp,
            .probe={.next=now+700,.searches=1}}};
        return true;
    }
    if (captured && transition && !stamp) {
        *d=(CCPMDiscovery){.lastSearch=now,.stream={.probe={.next=now+700,.searches=1}}};
        return true;
    }
    return CCPMDiscoveryDue(d,now,stamp,transition);
}
