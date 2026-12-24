#pragma once
#include "VideoPresentation.h"
// A closing notification keeps the already admitted service's final frame.
// It is never a grant to start a player, and is never sent as a request.
enum { CCVRemoteParked = CCVRemoteMovie + 1 };
typedef struct {
    uint64_t epoch;
    bool held;
    unsigned resumeGrant;
} CCVVolumeDismiss;
static inline bool CCVLiveGrant(unsigned grant) {
    return grant==CCVRemoteMovie || grant==CCVRemotePoster;
}
static inline bool CCVHoldVolume(CCVVolumeDismiss *v,CCVPhase phase,bool selected,
                                 bool expanded,bool visible,unsigned grant) {
    if (v->held || !selected || expanded || (!visible && !CCVLiveGrant(grant)) ||
        (phase!=CCVPresented && phase!=CCVClosing)) return false;
    v->epoch++;
    v->held=true;
    v->resumeGrant=CCVLiveGrant(grant)?grant:CCVRemoteOff;
    return true;
}
static inline unsigned CCVReleaseVolume(CCVVolumeDismiss *v,bool returning) {
    unsigned grant=returning && v->held?v->resumeGrant:CCVRemoteOff;
    v->held=false;v->resumeGrant=0;v->epoch++;
    return grant;
}
static inline bool CCVReleasePending(CCVVolumeDismiss v,uint64_t epoch,CCVPhase phase) {
    return v.held && v.epoch==epoch && phase==CCVPresented;
}
static inline bool CCVTransientTile(CCVRoute old,CCVRoute next,CCVPhase phase,
                                    bool manual,bool expanded) {
    return !manual && !expanded && phase==CCVPresented && next==CCVTileTrack &&
        (old==CCVLocalTrack || old==CCVServiceTrack);
}
