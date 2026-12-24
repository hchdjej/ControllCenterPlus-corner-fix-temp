#pragma once
#include <math.h>
#include <stdbool.h>
#include <stdint.h>
#include <stddef.h>

typedef enum { CCPMPrevious, CCPMPlay, CCPMPause, CCPMNext, CCPMArtCount } CCPMArtSlot;
static inline CCPMArtSlot CCPMSlotForButton(int button, bool playing) {
    if (button==0) return CCPMPrevious;
    if (button==2) return CCPMNext;
    return playing ? CCPMPause : CCPMPlay;
}

typedef enum { CCPMNowPlaying, CCPMIdlePrompt, CCPMIdleEmpty, CCPMIdleButtons } CCPMIdleMode;
typedef struct {
    CCPMIdleMode mode;
    bool canReveal, revealed;
} CCPMIdleState;
static inline void CCPMUpdateIdle(CCPMIdleState *state, bool master, bool hide, bool keep,
                                  bool playing, bool hasMetadata, double duration) {
    bool idle=master && !playing && !hasMetadata && duration<=.1;
    state->canReveal=idle && hide && !keep;
    if (!state->canReveal) state->revealed=false;
    if (!idle) state->mode=CCPMNowPlaying;
    else if (!hide || state->revealed) state->mode=CCPMIdlePrompt;
    else state->mode=keep ? CCPMIdleButtons : CCPMIdleEmpty;
}
static inline void CCPMTapTwice(CCPMIdleState *state) {
    if (!state->canReveal) return;
    state->revealed=!state->revealed;
    state->mode=state->revealed ? CCPMIdlePrompt : CCPMIdleEmpty;
}

// The picker writes only premultiplied, square thumbnails and frame times.
// Same native little-endian format in Settings and SpringBoard on arm64.
enum {
    CCPMArtMagic=0x31414d43, CCPMArtFrameLimit=120, CCPMArtMaxEdge=120,
    CCPMArtPixelLimit=720000, CCPMArtSourceLimit=2000,
    CCPMArtMaxBytes=12+CCPMArtFrameLimit*4+CCPMArtPixelLimit*4
};
typedef struct {
    uint32_t magic, side, count;
} CCPMArtHeader;
static inline CCPMArtHeader CCPMPlanArt(size_t count) {
    if (!count || count>CCPMArtSourceLimit) return (CCPMArtHeader){0};
    uint32_t frames=count>CCPMArtFrameLimit ? CCPMArtFrameLimit : (uint32_t)count;
    uint32_t edge=(uint32_t)sqrt(CCPMArtPixelLimit/frames);
    if (edge>CCPMArtMaxEdge) edge=CCPMArtMaxEdge;
    return (CCPMArtHeader){CCPMArtMagic,edge,frames};
}
static inline size_t CCPMArtLength(CCPMArtHeader header) {
    if (header.magic!=CCPMArtMagic || !header.count || header.count>CCPMArtFrameLimit ||
        header.side<1 || header.side>CCPMArtMaxEdge ||
        header.count*header.side*header.side>CCPMArtPixelLimit) return 0;
    return sizeof(header)+header.count*(4+4*header.side*header.side);
}
static inline size_t CCPMFirstFrame(size_t index,size_t original,size_t retained) {
    return index*original/retained;
}
static inline uint32_t CCPMDelayMilliseconds(double seconds) {
    if (!isfinite(seconds) || seconds<=0) return 100;
    uint32_t ms=(uint32_t)llround(fmin(seconds,60.)*1000.);
    return ms?ms:100;
}
static inline bool CCPMArtTimes(const uint32_t *delays, size_t count, double *keys, double *seconds) {
    if (!count || count>CCPMArtFrameLimit) return false;
    uint64_t total=0;
    for (size_t i=0;i<count;i++) {
        if (!delays[i] || delays[i]>1200000) return false;
        keys[i]=(double)total;
        total+=delays[i];
    }
    for (size_t i=0;i<count;i++) keys[i]/=total;
    *seconds=(double)total/1000.;
    return true;
}
