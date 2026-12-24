#pragma once
#include <stdbool.h>
#include <stdint.h>

// Only the dedicated Low Power module uses the system reading. A stale
// selected accessibility trait must not keep its highlight on after OFF.
enum { CCPPowerSlot = 8 };
typedef struct { bool controller,button; } CCPPowerRepair;
static inline CCPPowerRepair CCPPowerCompare(bool enabled,bool attached,bool system,
                                            bool canReflect,bool controller,bool button) {
    bool live=enabled && attached;
    return (CCPPowerRepair){ live && canReflect && controller!=system,
                            live && button!=system };
}
static inline bool CCPPowerCurrent(uint64_t ticket,uint64_t current,bool same,bool enabled) {
    return ticket==current && same && enabled;
}
static inline bool CCPPowerHighlight(int slot,bool system,bool generic) {
    return slot==CCPPowerSlot?system:generic;
}

// One request awaiting OS confirmation, plus the parity of later taps.
// Observations never toggle intent. Only a tap can create new intent.
typedef struct { bool pending,requested,desired; } CCPPowerSequence;
typedef enum { CCPPowerIdle,CCPPowerWait,CCPPowerIssue } CCPPowerDecision;
static inline CCPPowerDecision CCPPowerAdvance(CCPPowerSequence *s,bool actual,bool tap) {
    if (!s->pending) {
        if (!tap) return CCPPowerIdle;
        s->desired=!actual;
    } else {
        if (tap) s->desired=!s->desired;
        if (actual!=s->requested) return CCPPowerWait;
        if (actual==s->desired) {
            s->pending=false;
            return CCPPowerIdle;
        }
    }
    s->pending=true;
    s->requested=s->desired;
    return CCPPowerIssue;
}
