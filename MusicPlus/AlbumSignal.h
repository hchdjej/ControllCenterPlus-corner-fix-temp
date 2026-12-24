#pragma once
#include <stdbool.h>
#include <stdint.h>
#include <math.h>

// Milliseconds of monotonic uptime. A recent zero frame is real silence.
// Never let a stale snapshot or a previous panel session trigger a pulse.
enum CCPMSource { CCPMWaiting, CCPMDirect, CCPMWave, CCPMSilence, CCPMTempo, CCPMLocal };
static inline bool CCPMRecent(uint64_t now, uint64_t stamp, uint64_t limit) {
    return stamp && now>=stamp && now-stamp<=limit;
}
static inline enum CCPMSource CCPMSelectSource(bool active,uint64_t now,uint64_t started,
                  uint64_t direct,double peak,uint64_t wave,double alternate,double bpm) {
    (void)bpm; // legacy caller parameter, never a substitute for measured levels
    if (!active || !started || started>now) return CCPMWaiting;
    bool a=direct>=started && CCPMRecent(now,direct,120);
    bool b=wave>=started && CCPMRecent(now,wave,120);
    if (a && peak>0 && peak<=1) return CCPMDirect;
    if (b && alternate>0 && alternate<=1) return CCPMWave;
    if (a || b || (direct>=started && CCPMRecent(now,direct,800)) ||
                  (wave>=started && CCPMRecent(now,wave,800))) return CCPMSilence;
    return CCPMWaiting;
}
static inline double CCPMPeak(const double *x,unsigned n) {
    double peak=0;
    for (unsigned i=0; i<n; ++i) if (x[i]>peak && x[i]<=1.) peak=x[i];
    return peak;
}
// A single narrow band can be lost in a 72-bin mean. Retain a fraction
// of the measured peak. A zero input cannot create new particles.
static inline double CCPMParticleLevel(double mean,double peak) {
    if (!(peak>0 && peak<=1.)) return 0;
    return fmax(mean>0 && mean<=1.?mean:0, .56*peak);
}
static inline unsigned CCPMSparkBudget(unsigned limit, double level, double previous,
                                       double since, bool first) {
    if (!limit || limit>50 || !(level>=.004 && level<=1)) return 0;
    if (!first && !(since>=.050 && (level>previous+.05 || since>=.108-.043*level))) return 0;
    unsigned count=1u+(first || level>.08)+(level>.62 || level>previous+.08);
    return count>limit ? limit : count;
}
// Origin sits outside the visible cover even for square artwork.
// The parent applies the zoom and screen-space scale once.
static inline double CCPMSparkOrigin(double dx,double dy,double corner,double extra) {
    double major=fmax(fabs(dx),fabs(dy));
    double r=fmax(0.,fmin(32.,corner)), offset=32.-r;
    if (!(major>=.70 && major<=1.)) return 34.;
    double radius=32./major;
    if (fmin(fabs(dx),fabs(dy))*radius>offset) {
        double d=offset*(fabs(dx)+fabs(dy));
        radius=d+sqrt(fmax(0.,d*d-2.*offset*offset+r*r));
    }
    return fmin(45.255,fmax(32.,radius))+2.+fmax(0.,fmin(11.,extra));
}

// Split a single user-selected budget across the two renderers. Avoid
// allocating two full particle sets when the ring and bar art are combined.
static inline unsigned CCPMOuterSparks(unsigned total,bool ring,bool bars) {
    if (!bars) return total;
    return ring && total>1 ? total*3/5:0;
}
// Particle geometry is in the same 64-unit coordinates as the ring. Use a
// low-discrepancy sequence so successive births spread around the perimeter.
typedef struct {
    double dx,dy,radius,speed,spin,rotation,life,maxLife;
    unsigned style;
} FMRingParticle;
typedef struct {
    double left,top,right,bottom;
    double barStart,barEnd,barTop; // relative to the cover center
} CCPMSparkArea;
static inline void CCPMNewSpark(FMRingParticle *p,unsigned serial,double energy,
                                double jitter,double r,double v,unsigned style) {
    double a=fmod(serial*.38196601125010515+.014*(jitter-.5),1.);
    double angle=6.283185307179586*a;
    p->dx=cos(angle);p->dy=sin(angle);
    p->speed=7.+5.*v+4.*energy;
    p->spin=(jitter-.5)*2.2;
    p->rotation=r*6.283185307179586;
    p->life=p->maxLife=1.15+.68*v;
    p->style=style%4;
}
// A transparent particle is returned to the pool as soon as it passes the
// visible margin. Its opacity never jumps on a song or panel-size change.
static inline double CCPMStepSpark(FMRingParticle *p,double dt,CCPMSparkArea area,double scale) {
    p->life-=dt;
    if (p->life<=0 || !(scale>0)) {p->life=0;return 0;}
    p->radius+=dt*p->speed;
    p->rotation+=dt*p->spin;
    double x=p->dx*p->radius*scale, y=p->dy*p->radius*scale;
    double margin=fmin(fmin(area.left+x,area.right-x),fmin(area.top+y,area.bottom-y));
    if (area.barEnd>area.barStart) {
        // Fade at the edge of the spectrum too. Use the maximum possible
        // column height to avoid brightness flutter with every peak.
        double dx=fmax(area.barStart-x,x-area.barEnd);
        margin=fmin(margin,fmax(dx,area.barTop-y)-1.);
    }
    if (margin<=2) {p->life=0;return 0;}
    return fmin(1.,(margin-2.)*.20)*fmin(1.,p->life/.43)*fmin(1.,.16+(p->maxLife-p->life)/.115);
}

// Use acquisition time for gaps. Re-reading a cached frame must not renew
// its lease. Silence can be intentional, so allow it more time. Stop probing
// once the direct signal remains healthy across route changes.
static inline bool CCPMWantsWave(bool eligible,bool subscribed,uint64_t now,uint64_t lastLive,
                                 uint64_t lastPacket,uint64_t healthySince) {
    if (!eligible || !lastLive || now<lastLive) return false;
    if (healthySince) return subscribed && now>=healthySince && now-healthySince<800;
    if (subscribed) return true;
    return now-lastLive >= (CCPMRecent(now,lastPacket,120)?800u:120u);
}
