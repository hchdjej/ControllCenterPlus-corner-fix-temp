#pragma once
#include <stdbool.h>
#include <math.h>

// Reject coloured state fills, including the active blue and green discs.
static inline bool CCPDarkPlate93(double r,double g,double b,double alpha) {
    if (!(alpha>0 && r>=0 && g>=0 && b>=0)) return false;
    double hi=fmax(r,fmax(g,b)),lo=fmin(r,fmin(g,b));
    return hi<=.42 && hi-lo<=.065;
}
static inline bool CCPBackdropLeaf93(bool dedicated,bool hasContents,bool hasChildren,
                                    bool foreground,bool coloured) {
    return dedicated && !hasContents && !hasChildren && !foreground && !coloured;
}
