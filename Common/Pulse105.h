#pragma once
#include <math.h>
#include <stdint.h>
typedef struct {
    double previous[96], hit[3], amplitude[3], last, kick, snap, angle, clock, audioClock;
    unsigned serial;
} CCPulse105;

// Positive changes in low and upper bands, with time-based release.
static inline void CCBeatTimed110(CCPulse105 *s,const double *v,unsigned n,double dt,double speed) {
    dt=dt>0 && dt<.25?dt:1./60;
    // Gate transients in real time. Only the visual envelope and phase
    // use the selected speed, so switching layouts cannot manufacture hits.
    s->audioClock+=dt;
    dt*=speed;
    s->clock+=dt;
    double low=0,high=0;
    for(unsigned i=0;i<n;i++) {
        double a=fmin(1,fmax(0,v[i])),rise=fmax(0,a-s->previous[i]);
        s->previous[i]=a;
        if(i*4<n) low=fmax(low,rise);
        else high=fmax(high,rise);
    }
    s->kick*=exp(-5.8*dt);
    s->snap=fmax(s->snap*exp(-9*dt),fmin(1,high*5));
    double strength=fmax(low,.46*high);
    if(strength>.024 && (!s->serial || s->audioClock-s->last>.15)) {
        unsigned k=s->serial++%3;
        s->hit[k]=s->clock;
        s->last=s->audioClock;
        s->amplitude[k]=s->kick=fmin(1,.46+strength*5);
    }
    s->angle=fmod(s->angle+dt*(1.6+6*s->kick),6.28318530718);
}
static inline void CCBeat105(CCPulse105 *s,const double *v,unsigned n,double dt) {
    CCBeatTimed110(s,v,n,dt,1);
}
