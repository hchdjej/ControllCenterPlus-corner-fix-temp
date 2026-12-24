#pragma once
#include <stdbool.h>
#include <math.h>

// Compare IDs only if at least one stable signature is unavailable.
// A known app switch always invalidates the previous metadata and any seek.
static inline bool CCPMTrackChanged(bool newApp, bool comparable, bool sameSignature, bool sameID) {
    return newApp || (comparable ? !sameSignature : !sameID);
}

static inline bool CCPMSeekAvailable(bool running, bool supported, bool awaitingTrack, double duration) {
    return running && supported && !awaitingTrack && isfinite(duration) && duration > .1;
}

