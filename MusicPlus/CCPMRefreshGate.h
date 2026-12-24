#pragma once
#include <stdbool.h>
#include <stdint.h>

// Both MediaRemote replies and all state changes run on the main queue.
// Do not start a new scan on every notification: if replies take longer than
// the minimum spacing, doing so can invalidate every reply indefinitely.
enum { CCPMWaitForInfo = 1, CCPMWaitForPlaying = 2 };
typedef struct {
    uint64_t serial;
    double nextAllowed, timeout;
    unsigned waiting;
} CCPMRefreshGate;

static inline void CCPMCancelScan(CCPMRefreshGate *s) {
    *s = (CCPMRefreshGate){ .serial = s->serial + 1 };
}

static inline double CCPMScanDelay(const CCPMRefreshGate *s, double now) {
    double deadline = s->waiting ? s->timeout : s->nextAllowed;
    return deadline > now ? deadline - now : 0;
}

static inline uint64_t CCPMStartScan(CCPMRefreshGate *s, double now, bool queryPlaying) {
    s->nextAllowed = now + .12;
    s->timeout = now + .65; // allow recovery when a player never answers
    s->waiting = CCPMWaitForInfo | (queryPlaying ? CCPMWaitForPlaying : 0);
    return ++s->serial;
}

static inline bool CCPMReceiveReply(CCPMRefreshGate *s, uint64_t serial, unsigned reply) {
    if (serial != s->serial || !(s->waiting & reply)) return false;
    s->waiting &= ~reply;
    return true;
}
