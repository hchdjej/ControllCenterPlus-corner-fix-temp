#pragma once
#include "CCPMAlbumLayout76.h"
#include "../MusicPlus/AlbumSignal.h"

// The source badge sits above the lower-right corner of the expanded cover.
// Its bounds are in panel points, while particle radii use the album scale.
static inline double CCPMStepFit79(FMRingParticle *p,double dt,CCPMSparkArea area,
                                   double scale,double badgeSide) {
    double fade=CCPMStepSpark(p,dt,area,scale);
    if (fade>0 && badgeSide>0 && p->dx>0 && p->dy>0) {
        double x=p->dx*p->radius*scale,y=p->dy*p->radius*scale;
        double edge=fmax(16.,22*badgeSide/76.);
        double lo=badgeSide*.5-.59*edge,hi=lo+edge;
        double clearance=fmax(fmax(lo-x,x-hi),fmax(lo-y,y-hi))-2.;
        if (clearance<=0) {p->life=0;return 0;}
        fade*=fmin(1.,clearance*.25);
    }
    return fade;
}

// When the only particle is cut off during fade-in by a new layout,
// fill its vacated slot using the current measurement. Silence still wins.
static inline bool CCPMRefillSolo79(unsigned limit,double energy,double age) {
    return limit==1 && age>=0 && age<.115 && CCPMSparkBudget(1,energy,0,0,true);
}

// After a resize several old trajectories can meet a new boundary on the
// same tick. Only the last disappearing particle may reclaim one slot.
// The live level must still meet the normal birth threshold.
static inline bool CCPMRefill80(const FMRingParticle *pool,unsigned limit,double energy,double age) {
    if (!pool || !limit || limit>50 || !CCPMRefillSolo79(1,energy,age)) return false;
    for (unsigned i=0;i<limit;i++) if (pool[i].life>0) return false;
    return true;
}

// A birth can land directly under the spectrum or outside a compact tile.
// Try a reflection before spending a layer update. Keep the same particle,
// energy, random values and count. A live particle never changes direction.
static inline double CCPMStartFit79(FMRingParticle *p,double dt,CCPMSparkArea area,double scale,
                                    double badgeSide,double corner,double extra,const double *ring,
                                    double start,double strength,double reach,bool solo) {
    double origin=CCPMSparkOrigin(p->dx,p->dy,corner,extra);
    unsigned index=ring?(unsigned)(lrint(atan2(p->dy,p->dx)*(72./6.283185307179586))+90)%72:0;
    // A single particle has no neighbours to cover a clipped fade-in.
    // Prefer a direction with room over a barely visible first step.
    double best=0;
    FMRingParticle kept={0};
    // On short expanded panels all four reflections can hit one edge.
    // Rotate once only when none of those gave enough initial clearance.
    for (unsigned i=0;i<8;i++) {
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
        if (fade>=(solo?.99*fmin(1.,.16+dt/.115):.12)) {*p=q;return fade;}
        if (fade>best) {kept=q;best=fade;}
    }
    if (best>0) {*p=kept;return best;}
    p->life=0;
    return 0;
}
