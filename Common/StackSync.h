#pragma once
#include <stdbool.h>
#include <stdint.h>

// Main-queue ownership. A delayed action from an older preference change must
// never restore a group after the user has already switched it off.
typedef struct {
    uint64_t generation;
    bool enabled;
    bool pending;
    unsigned attempts;
} CCPStackSync;

enum { CCPStackMaxAttempts = 4 };
static inline uint64_t CCPStackRequest(CCPStackSync *sync, bool enabled) {
    sync->generation++;
    sync->enabled=enabled;
    sync->pending=true;
    sync->attempts=0;
    return sync->generation;
}
static inline bool CCPStackCurrent(CCPStackSync sync, uint64_t generation, bool active) {
    return sync.pending && sync.generation==generation && sync.enabled==active;
}
static inline unsigned CCPStackRetryDelay(CCPStackSync *sync) {
    if (sync->attempts>=CCPStackMaxAttempts) return 0;
    if (++sync->attempts==CCPStackMaxAttempts) return 0;
    return 150u << (sync->attempts-1);
}
// Recheck the persisted switch only when the provider could not be reached.
// A successful sync leaves subsequent manual reordering entirely to iOS.
static inline bool CCPStackCanResume(CCPStackSync sync) {
    return sync.pending && sync.attempts==CCPStackMaxAttempts;
}

static inline bool CCPStackResume(CCPStackSync *sync) {
    if (!CCPStackCanResume(*sync)) return false;
    sync->attempts++;
    return true;
}

// A loaded collection or a completed expansion is an opportunity to apply
// a pending change now. Invalidate the old callback but never restart its
// timer budget. When idle, any number of these events are free.
static inline bool CCPStackOnReady(CCPStackSync *sync) {
    if (!sync->pending || !sync->attempts) return false;
    ++sync->generation;
    return true;
}
// A retry is redundant only after the original layout really was restored.
static inline bool CCPStackNeedsApply(bool enabled,bool haveRows,bool alreadyRestored) {
    return !enabled || haveRows || !alreadyRestored;
}

// When the panel opens in the same turn as a preference change, take
// ownership of the work before drawing. Invalidate the displaced callback.
// A pending retry with its own timer must not acquire another timer here.
static inline bool CCPStackOnPresentation(CCPStackSync *sync,bool applying) {
    if (applying || !sync->pending) return false;
    if (sync->attempts==0) {
        ++sync->generation;
        return true;
    }
    return CCPStackResume(sync);
}
