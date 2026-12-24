#pragma once
#include <stdbool.h>
#include <stdint.h>

// Run only on a producer's existing queue. An unavailable notifyd should
// neither leave a periodic fallback running forever after it recovers nor
// trigger high-frequency registration work on each audio/display callback.
typedef struct {
    uint64_t next;
    unsigned failures;
} CCPMDemandRetry119;
static inline bool CCPMDemandAttempt119(CCPMDemandRetry119 *retry,uint64_t now,bool busy) {
    if (busy || now<retry->next) return false;
    uint64_t delay=UINT64_C(1000)<<retry->failures;
    if (retry->failures<5) ++retry->failures;
    retry->next=now+delay;
    return true;
}
