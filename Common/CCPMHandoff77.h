#pragma once
#include <stdbool.h>
#include <stdint.h>

// Keep the audio subscription during the window handoff only. Display
// drawing stops immediately and a confirmed close always wins.
static inline unsigned CCPMMoveGraceMS(bool recording,bool resizing) {
    return (recording || resizing)?450u:100u;
}
static inline bool CCPMKeepLayout(bool visible,bool parked,bool moving,bool playing,
                                  bool showingSong,bool previouslyValid,bool empty) {
    return visible && !parked && moving && playing && showingSong && previouslyValid && empty;
}
enum CCPMVisibility77 { CCPMUnchanged,CCPMWaitForLayout,CCPMPark,CCPMDismiss };
static inline enum CCPMVisibility77 CCPMVisibilityAfterMove(bool moving,bool onScreen,
                                       bool attached,bool hosted,bool suppressed) {
    if (suppressed) return CCPMDismiss;
    if (onScreen) return CCPMUnchanged;
    if (moving) return CCPMWaitForLayout;
    // A live host can still restore alpha/bounds without another attach.
    return attached && hosted ? CCPMPark : CCPMDismiss;
}
