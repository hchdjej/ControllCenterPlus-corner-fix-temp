#pragma once
// Reference methods from the supplied 79 source. Names changed only for linking.
#include "../Common/CCPMSparkFit79.h"
static inline double FMRingEnvelope79(double *state, const double *target, double *output) {
    double sum = 0, peak = 0, curvePeak = 0, smoothPeak = 0, curve[72];
    for (unsigned i = 0; i < 72; ++i) {
        double t = FMUnit(target[i]), delta = t - state[i];
        double rate = delta > 0 ? fma(t, .1, .46) : .12;
        state[i] = FMUnit(fma(delta, rate, state[i]));
        sum += state[i];
        peak = fmax(peak, state[i]);
    }
    for (unsigned i = 0; i < 72; ++i) {
        double c = fma(state[(i + 71) % 72], 1./6., state[i] * (4./6.));
        curve[i] = fma(state[(i + 1) % 72], 1./6., c);
        curvePeak = fmax(curvePeak, curve[i]);
    }
    for (unsigned i = 0; i < 72; ++i) {
        double c = fma(curve[(i + 71) % 72], .1, curve[i] * .8);
        output[i] = fma(curve[(i + 1) % 72], .1, c);
        smoothPeak = fmax(smoothPeak, output[i]);
    }
    double gain = 1;
    if (peak > .001 && curvePeak > .001) gain = fmax(.92, fmin(1.1, peak / curvePeak));
    if (smoothPeak * gain > 1) gain = 1 / smoothPeak;
    for (unsigned i = 0; i < 72; ++i) output[i] *= gain;
    return sum / 72.;
}

static inline double CCPMBaselineFit79(FMRingParticle *p,double dt,CCPMSparkArea area,double scale,
                                    double badgeSide,double corner,double extra,const double *ring,
                                    double start,double strength,double reach,bool solo) {
    double origin=CCPMSparkOrigin(p->dx,p->dy,corner,extra);
    unsigned index=ring?(unsigned)(lrint(atan2(p->dy,p->dx)*(72./6.283185307179586))+90)%72:0;
    // A single particle has no neighbours to cover a clipped fade-in.
    // Prefer a direction with room over a barely visible first step.
    double best=0;
    FMRingParticle kept={0};
    for (unsigned i=0;i<(solo?8u:4u);i++) {
        FMRingParticle q=*p;
        if (i&4) {q.dx=-p->dy;q.dy=p->dx;}
        if (i&1) q.dy=-q.dy;
        if (i&2) q.dx=-q.dx;
        q.radius=origin;
        if (ring) {
            unsigned j=(i&4)?(index+18)%72:index;
            if (i&1) j=(108-j)%72;
            if (i&2) j=(72-j)%72;
            q.radius=fmax(origin,CCPMTip76(start,ring[j],strength,reach)+3.5);
        }
        double fade=CCPMStepFit79(&q,dt,area,scale,badgeSide);
        if (!(fade>0)) continue;
        if (!solo || fade>=.99*fmin(1.,.16+dt/.115)) {*p=q;return fade;}
        if (fade>best) {kept=q;best=fade;}
    }
    if (best>0) {*p=kept;return best;}
    p->life=0;
    return 0;
}
