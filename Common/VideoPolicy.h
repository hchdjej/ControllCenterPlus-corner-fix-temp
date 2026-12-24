#pragma once
#include <stdbool.h>
#include <stdint.h>
// Preserve the first 15 serialized slots. Six split controls follow the
// static catalog, then device-specific system identifiers.
enum { CCVVPN112=48, CCVSplit112=51, CCVDevice112=57, CCVCount=64 };
typedef uint64_t CCVMask;
static inline bool CCVIsSplit112(int slot) {return slot>=CCVSplit112 && slot<CCVDevice112;}
static inline int CCVPart112(int kind) {return (unsigned)kind<6 ? CCVSplit112+kind:-1;}
typedef enum { CCVHide,CCVStill,CCVShare,CCVPlay } CCVAction;
typedef struct {
    bool presented,recording,saving,hot,reduce;
} CCVEnvironment;
// Bound original-size decoders independently of screen capture. The
// compact source and frame delivery policy is in VideoPlan.h.
static inline unsigned CCVLimit(CCVEnvironment e) {
    if (!e.presented || e.hot || e.reduce) return 0;
    return 4;
}
static inline CCVAction CCVDecide(CCVEnvironment e, int slot, bool enabled, bool visible,
                                  bool hasPoster, bool movie, bool shared, unsigned used) {
    if (!e.presented || !enabled || !visible || !hasPoster || slot<0 || slot>=CCVCount) return CCVHide;
    unsigned limit=CCVLimit(e);
    if (!movie || !limit) return CCVStill;
    if (shared) return CCVShare;
    return used<limit?CCVPlay:CCVStill;
}
