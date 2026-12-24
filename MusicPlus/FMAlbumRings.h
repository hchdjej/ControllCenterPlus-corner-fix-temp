#pragma once
#include <stdbool.h>
#include <math.h>

// Coordinates before the common artwork scale. Both radii grow together
// during beat animation. A 4.4 pt round stroke extends 2.2 pt at either end.
typedef struct { double outer, start; } FMAlbumRadii;
static inline FMAlbumRadii FMAlbumGeometry(bool both, double width) {
    if (!both) return (FMAlbumRadii){36., 32.75};
    width = isfinite(width) ? fmin(10., fmax(.05, width)) : 3.;
    double edge = fmax(36., 32.75 + width);
    return (FMAlbumRadii){edge, edge + 3.};
}
static inline double FMSpokeEnd(double start, double level, double strength) {
    return start + 2.5 + 8.5 * level * strength;
}
