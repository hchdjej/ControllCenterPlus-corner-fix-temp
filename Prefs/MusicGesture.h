#pragma once
#include <stdbool.h>
#include <math.h>

// Only normalized steps enter this state. The thumb and readout follow the
// finger immediately, while the preferences daemon sees the final value once.
typedef struct {
    double displayed, saved, lastPulse;
    bool initialized, hasPulse;
} CCPMSettingGesture;
typedef struct {
    bool redraw, persist, pulse;
} CCPMSettingChange;

static inline CCPMSettingChange CCPMSettingUpdate(CCPMSettingGesture *g, double value,
                                               bool tracking, double now) {
    CCPMSettingChange result = {false, false, false};
    if (!isfinite(value)) return result;
    if (!g->initialized) {
        g->initialized = true;
        g->displayed = g->saved = value;
        result.redraw = true;
        return result;
    }
    if (g->displayed != value) {
        g->displayed = value;
        result.redraw = true;
        if (!tracking || !g->hasPulse || now - g->lastPulse >= 0.05) {
            result.pulse = true;
            g->lastPulse = now;
            g->hasPulse = true;
        }
    }
    if (!tracking && value != g->saved) {
        result.persist = true;
        g->saved = value;
    }
    return result;
}
