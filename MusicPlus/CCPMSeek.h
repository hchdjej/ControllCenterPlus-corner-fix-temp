#pragma once
#include <math.h>
#include <stdbool.h>

// Keep an in-flight seek separate from the last position reported by the
// player. A cancelled gesture must never issue a command or retain its preview.
typedef struct {
    double current, preview;
    bool dragging;
} CCPMSeek;

static inline double CCPMUnit(double x) {
    return isfinite(x) ? fmax(0, fmin(1, x)) : 0;
}
static inline double CCPMProgressForTouch(double x, double width) {
    return CCPMUnit(x / fmax(1, width));
}
static inline double CCPMSeekPosition(const CCPMSeek *s) {
    return s->dragging ? s->preview : s->current;
}
static inline void CCPMSeekMove(CCPMSeek *s, double x, double width) {
    s->dragging = true;
    s->preview = CCPMProgressForTouch(x, width);
}
static inline bool CCPMSeekFinish(CCPMSeek *s, bool commit) {
    if (!s->dragging) return false;
    s->dragging = false;
    if (commit) s->current = s->preview;
    s->preview = s->current;
    return commit;
}
