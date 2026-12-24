#pragma once
#include <math.h>
#include "../Common/Cadence84.h"
#include <stdbool.h>
#include "FMAlbumRings.h"
#include "../Audio/FMDSP.h"
// 0x35748–0x35aa0. The ring uses two circular filters and peak compensation.
// The cubic B-spline in the binary is sampled at the 72 integer control points.
// Advancing the 72 envelopes is also needed for intermediate substeps.
// The spline and output gain do not feed back into the state or beat.
static inline double FMAdvanceRing84(double *state,const double *target,double *maximum,double fraction) {
    double sum=0,peak=0;
    for (unsigned i = 0; i < 72; ++i) {
        double t = FMUnit(target[i]), delta = t - state[i];
        double rate = delta > 0 ? fma(t, .1, .46) : .12;
        state[i] = FMUnit(fma(delta, CCPCoefficient84(rate,fraction), state[i]));
        sum += state[i];
        if (maximum) peak = fmax(peak, state[i]);
    }
    if (maximum) *maximum=peak;
    return sum/72.;
}
static inline double FMAdvanceRing80(double *state,const double *target,double *maximum) {
    return FMAdvanceRing84(state,target,maximum,1);
}
static inline double FMRingEnvelope84(double *state, const double *target, double *output,double fraction) {
    double peak=0,curvePeak=0,smoothPeak=0,curve[72];
    double energy=FMAdvanceRing84(state,target,&peak,fraction);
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
    return energy;
}

static inline double FMRingEnvelope(double *state,const double *target,double *output) {
    return FMRingEnvelope84(state,target,output,1);
}

typedef struct { double baseline, pulse, scale; } FMBeatState;

// 0x35264–0x353d8. Keep the baseline slow and cap the artwork at +22%.
static inline double FMBeatStep84(FMBeatState *s, double energy, double strength,double fraction) {
    double e = FMUnit(energy);
    if (s->baseline <= .001) s->baseline = e;
    s->baseline = fma(e - s->baseline, CCPCoefficient84(.028,fraction), s->baseline);
    double onset = fmax(0., e - fma(s->baseline, 1.08, .025));
    double drive = fmin(1., fma(onset, 5.6, .55 * fmax(0., e - .58)));
    s->pulse = drive > s->pulse ? fma(drive - s->pulse, CCPCoefficient84(.72,fraction), s->pulse) : (1.-CCPCoefficient84(.21,fraction)) * s->pulse;
    double desired = 1 + fmin(.22, (.095 * s->pulse) * strength);
    s->scale = fma(desired - s->scale, CCPCoefficient84(desired > s->scale ? .58 : .20,fraction), s->scale);
    return s->scale;
}

static inline double FMBeatStep(FMBeatState *s,double energy,double strength) {
    return FMBeatStep84(s,energy,strength,1);
}
// Same dynamics at 20, 30 and 60 Hz. Only the final visible response
// needs the two spatial filters. The cover still advances at each step.
static inline double FMRenderRing80(double *state,const double *target,double *response,
                                      unsigned steps,FMBeatState *beat,double strength) {
    double energy=0;
    for (unsigned i=0;i<steps;i++) {
        energy=(response && i+1==steps)?FMRingEnvelope(state,target,response)
                                       :FMAdvanceRing80(state,target,NULL);
        if (beat) FMBeatStep(beat,energy,strength);
    }
    return energy;
}

// 0x35360–0x353d8 uses a separate branch when playback stops. Feeding
// zeroes through FMBeatStep would keep driving the scale with old pulses.
static inline double FMReleaseBeat(FMBeatState *s) {
    s->baseline *= .92;
    s->pulse *= .72;
    double next = fma(1. - s->scale, s->scale < 1 ? .58 : .20, s->scale);
    s->scale = fabs(next - 1.) < .0005 ? 1. : next;
    return s->scale;
}

// 0x35eac–0x35ef8. From maximum intensity the ring takes 47 frames
// (0.88^47 < .0025) and the beat takes 27 frames (0.22 * 0.8^27 < .0006).
enum { FMReleaseFrameLimit = 48 };
static inline int FMAtRest(double energy, double scale) {
    return energy <= .0025 && fabs(scale - 1.) <= .0006;
}

// 0x35d54–0x35de0. The middle and inner strokes share the 0.8 drive.
typedef struct { float outer, soft, core; } FMGlow;
static inline FMGlow FMRingGlow(double energy, double alpha) {
    return (FMGlow){(.42 + fmin(.4, energy * 1.2)) * alpha,
                    (.66 + fmin(.28, energy * .8)) * alpha,
                    (.80 + fmin(.2, energy * .8)) * alpha};
}

// Keep the outermost stroke and both caps inside the title / seek margins.
static inline double CCPMDiscSide(double side,double room,bool ring,bool progress,
                                  double width,double strength,bool zoom) {
    double span=32.;
    if (progress) span=fmax(span,32.+width+.75);
    if (ring) span=FMSpokeEnd(FMAlbumGeometry(progress,width).start,1.,strength)+2.2;
    if (zoom) span*=1.22;
    return fmin(side,fmax(1.,room)*64./span);
}
static inline double CCPMAlbumAngle(double previous,double dt,double speed) {
    return fmod(previous+dt*fmin(5.,fmax(.2,speed))*6.283185307179586/18.,6.283185307179586);
}
