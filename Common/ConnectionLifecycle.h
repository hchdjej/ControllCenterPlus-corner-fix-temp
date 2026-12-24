#pragma once
#include "ConnectionInteraction.h"

// A valid transition can have no artwork (Reduce Motion, grouped layout,
// insufficient geometry). Its identity is the gate, never the renderer.
typedef enum {
    CCPTransitionIgnore, CCPTransitionBegin, CCPTransitionOpened,
    CCPTransitionClosed, CCPTransitionVerifyClose
} CCPTransitionAction;

static inline CCPTransitionAction CCPConnectionEvent(bool current,bool sameHost,bool opening,
        bool completed,bool requested,bool completion,bool nativeCompact) {
    if (!completion) {
        if (CCPSameTransition(sameHost,current,opening,requested)) return CCPTransitionIgnore;
        if (!requested && !current && nativeCompact) return CCPTransitionIgnore;
        return CCPTransitionBegin;
    }
    // A repeated didEnd(NO) must not schedule another layout. Some hosts
    // reassert compact mode every time that very layout is performed.
    if (!current || !sameHost || (completed && requested==opening)) return CCPTransitionIgnore;
    if (requested) return opening ? CCPTransitionOpened : CCPTransitionIgnore;
    if (opening && !nativeCompact) return CCPTransitionVerifyClose;
    return CCPTransitionClosed;
}

// A timeout only retires our own animation. Never infer that the user's
// native menu closed from a late frame or a missing UIKit completion.
typedef enum { CCPLeaveAlone, CCPReleaseArtwork, CCPReleaseTransition } CCPExpiry;
static inline CCPExpiry CCPConnectionExpiry(bool current,bool visible,bool opening,bool nativeExpanded) {
    if (!current) return CCPLeaveAlone;
    return visible && opening && nativeExpanded ? CCPReleaseArtwork : CCPReleaseTransition;
}

static inline bool CCPCompactAllowed(bool attached,bool reserved,bool expanded,bool transitioning) {
    return attached && !reserved && !expanded && !transitioning;
}
