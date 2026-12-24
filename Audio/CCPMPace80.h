#pragma once
#include <stdint.h>
#include <stdbool.h>

// One clock per producer, serialized by its existing owner. In capture
// mode a period is 100 thirds of a millisecond. Tolerate 8 ms of jitter
// but carry the error into the next interval. A late callback can bank
// at most one early interval (13.33 ms). Never queue catch-up work or refresh a missing packet.
typedef struct { uint64_t last; int credit; bool paced; } CCPMPace80;
static inline bool CCPMDue80(const CCPMPace80 *s,uint64_t now,bool paced) {
    if (!now || now<=s->last) return false;
    if (!s->last) return true;
    uint64_t dt=now-s->last;
    if (!paced || !s->paced) return dt>=16;
    return dt>=34 || (dt>=20 && 3*(int)dt+s->credit>=76);
}
// Commit only after accepting the data, or once per scheduled UI poll.
// A long suspension or a mode change starts a new period.
static inline void CCPMCommit80(CCPMPace80 *s,uint64_t now,bool paced) {
    int carry=0;
    if (paced && s->paced && now>s->last && now-s->last<75) {
        int next=s->credit+3*(int)(now-s->last)-100;
        carry=next>40?40:(next< -24?-24:next);
    }
    *s=(CCPMPace80){now,carry,paced};
}

// Hardware audio blocks arrive on a clock independent of the 30 Hz
// publisher. Keep the previous 31 ms acceptance for 31–33 ms streams.
// Accept a block earlier on a jittered interval. Below 28 ms require
// credit from a prior late block. This affects only the single mixer
// slot, never the DSP publication timer.
static inline bool CCPMMixerDue80(const CCPMPace80 *s,uint64_t now,bool paced) {
    if (!paced || !s->paced || !s->last) return CCPMDue80(s,now,paced);
    if (now<=s->last) return false;
    uint64_t dt=now-s->last;
    return dt>=31 || ((dt>=28 || s->credit>0) && CCPMDue80(s,now,true));
}
