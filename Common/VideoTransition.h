#pragma once
#include "VideoPolicy.h"

// The normal queue starts once settled. CCVLeadingMovie handles the primary
// early reader. Compact split controls also use CCVSplitStart113. A reversing gesture keeps
// its existing surfaces until UIKit confirms whether it finished or cancelled.
typedef enum { CCVHidden, CCVOpening, CCVPresented, CCVClosing } CCVPhase;
typedef struct {
    CCVPhase phase;
    uint64_t generation;
    uint64_t nextStartNS;
    bool wakePending;
} CCVTransition;
static inline bool CCVCanLayout(CCVTransition s) {
    return s.phase==CCVOpening || s.phase==CCVPresented;
}
static inline bool CCVMoveTo(CCVTransition *s,CCVPhase phase) {
    if (s->phase==phase || (phase==CCVClosing && s->phase==CCVHidden)) return false;
    s->phase=phase;
    s->generation++;
    s->wakePending=false;
    if (phase==CCVHidden) s->nextStartNS=0;
    return true;
}
static inline CCVPhase CCVCompletionPhase(CCVTransition s,uint64_t ticket,bool cancelled) {
    if (s.generation!=ticket) return s.phase;
    if (s.phase==CCVOpening) return cancelled?CCVHidden:CCVPresented;
    if (s.phase==CCVClosing) return cancelled?CCVPresented:CCVHidden;
    return s.phase;
}
static inline bool CCVCurrentWork(CCVTransition s,uint64_t ticket) {
    return ticket==s.generation && CCVCanLayout(s);
}
// Only a one-shot catch-up is needed. A second queued block is unnecessary
// when multiple thumbnails, status updates and layouts arrive in one turn.
typedef enum { CCVDefer, CCVStart, CCVSchedule } CCVStartDecision;
static inline CCVStartDecision CCVAdmitPlayer(CCVTransition *s,CCVEnvironment e,
                                              uint64_t nowNS,unsigned running,unsigned admitted) {
    if (s->phase!=CCVPresented || !CCVLimit(e) || running>=admitted || running>=CCVCount) return CCVDefer;
    if (nowNS>=s->nextStartNS) {
        uint64_t interval=(e.recording || e.saving)?33333334u:16666667u;
        s->nextStartNS=nowNS+interval;
        return CCVStart;
    }
    if (s->wakePending) return CCVDefer;
    s->wakePending=true;
    return CCVSchedule;
}
static inline CCVStartDecision CCVNextPlayer(CCVTransition *s,CCVEnvironment e,
                                              uint64_t nowNS,unsigned running) {
    return CCVAdmitPlayer(s,e,nowNS,running,CCVLimit(e));
}
static inline bool CCVConsumeWake(CCVTransition *s,uint64_t ticket) {
    if (!CCVCurrentWork(*s,ticket) || s->phase!=CCVPresented || !s->wakePending) return false;
    s->wakePending=false;
    return true;
}
