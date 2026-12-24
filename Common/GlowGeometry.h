#pragma once
#include <math.h>
#include <stdbool.h>
#include <stddef.h>

// All lengths are in points. Travel by distance, not by angle, so an
// elongated module has the same speed on its straights and its turns.
typedef struct {double x,y,nx,ny;} CCGPoint;
enum { CCGKnots=48, CCGMaxFrames=512, CCGMaxTail=64 };
typedef struct {
    CCGPoint knots[CCGKnots+1];
    double length[CCGKnots+1];
} CCGArc;
typedef struct {
    double w,h,inset,r,x,y,quarter,length,width,dot,period,radius,scale;
    int samples;
    const CCGArc *arc;
} CCGTrack;
enum { CCGSteps=22, CCGMin=1, CCGMax=5, CCGDefault=2 };
static inline int CCGLevel(double n) {
    return !isfinite(n)?CCGDefault:(int)round(fmin(CCGMax,fmax(CCGMin,n)));
}
static inline void CCGMeasure(CCGTrack *p) {
    p->length=2*(p->x+p->y)+4*p->quarter;
    // Ignore thickness when choosing a period. Changing it should not reset
    // a moving module to a different phase of a long-running system clock.
    double perimeter=2*(p->w+p->h)-(8.-6.283185307179586)*p->radius;
    p->period=fmax(2.1,fmin(5.34,2.6+(perimeter-280)*.0039));
    double pitch=fmin(2.55,sqrt(1.42*p->r));
    p->samples=(int)fmax(96,fmin(CCGMaxFrames,4*ceil(p->length/(pitch*4))));
}
static inline CCGTrack CCGFit(double w,double h,double radius,double level,double scale) {
    CCGTrack p={0};
    if (!isfinite(w)||!isfinite(h)||!isfinite(radius)||!isfinite(scale)||
        scale<1||scale>8||w<24||h<24||w>2048||h>2048) return p;
    p.w=w;p.h=h;p.scale=scale;
    p.width=round(CCGLevel(level)*scale)/scale;
    p.inset=.5*p.width+1./scale;
    p.dot=p.inset-.18/scale;
    double edge=fmin(w,h)*.5;
    p.radius=fmax(0.,fmin(edge,radius));
    // Only the moving tip needs a finite turn at a square corner.
    // The native rim and the clip keep the original radius, even at zero.
    p.r=fmax(fmax(fmax(1.55,(w+h)/242.),p.width*.5+.22),p.radius-p.inset);
    p.x=fmax(0.,w-2*(p.inset+p.r));p.y=fmax(0.,h-2*(p.inset+p.r));
    p.quarter=1.5707963267948966*p.r;
    CCGMeasure(&p);return p;
}
static inline CCGTrack CCGMake(double w,double h,double radius,double level) {
    return CCGFit(w,h,radius,level,3.);
}
// Local corner runs from the top tangent to the left tangent. Reuse that
// one measured quarter with mirrored coordinates, including on capsules.
static inline bool CCGUseArc(CCGTrack *p,const CCGArc *a) {
    if(!p->samples || !a || a->length[0]!=0) return false;
    for(int i=0;i<=CCGKnots;i++){
        CCGPoint q=a->knots[i];
        if(!isfinite(q.x)||!isfinite(q.y)||!isfinite(q.nx)||!isfinite(q.ny)||
           !isfinite(a->length[i])||q.x<p->inset-1e-6||q.y<p->inset-1e-6||
           q.x>p->w*.5+1e-6||q.y>p->h*.5+1e-6||
           (i && a->length[i]<=a->length[i-1]))return false;
    }
    if(fabs(a->knots[0].y-p->inset)>1e-6||fabs(a->knots[CCGKnots].x-p->inset)>1e-6)return false;
    p->arc=a;
    p->x=fmax(0.,p->w-2*a->knots[0].x);
    p->y=fmax(0.,p->h-2*a->knots[CCGKnots].y);
    p->quarter=a->length[CCGKnots];
    CCGMeasure(p);return true;
}
static inline CCGPoint CCGCorner(CCGTrack p,double d) {
    if (!p.arc) {
        double a=d/p.r,nx=-sin(a),ny=-cos(a);
        return (CCGPoint){p.inset+p.r*(1+nx),p.inset+p.r*(1+ny),nx,ny};
    }
    const CCGArc *arc=p.arc;
    int lo=0,hi=CCGKnots;
    while(hi-lo>1){int m=(hi+lo)/2;if(d<arc->length[m])hi=m;else lo=m;}
    CCGPoint a=arc->knots[lo],b=arc->knots[hi];
    double t=fmax(0.,fmin(1.,(d-arc->length[lo])/(arc->length[hi]-arc->length[lo])));
    double x=a.nx+(b.nx-a.nx)*t,y=a.ny+(b.ny-a.ny)*t;
    double len=sqrt(x*x+y*y);
    return (CCGPoint){a.x+t*(b.x-a.x),a.y+t*(b.y-a.y),x/len,y/len};
}
static inline CCGPoint CCGAt(CCGTrack p,double turns) {
    if (!p.samples || !isfinite(turns)) return (CCGPoint){0};
    double d=(turns-floor(turns))*p.length,half=p.length*.5;
    double a=(p.w-p.x)*.5,b=(p.h-p.y)*.5;
    bool flip=d>=half;
    if (flip)d-=half;
    CCGPoint q;
    if (d<p.x) q=(CCGPoint){a+d,p.inset,0,-1};
    else if ((d-=p.x)<p.quarter) {
        q=CCGCorner(p,d);q.x=p.w-q.x;q.nx=-q.nx;
    } else if ((d-=p.quarter)<p.y) q=(CCGPoint){p.w-p.inset,b+d,1,0};
    else {
        q=CCGCorner(p,p.quarter-(d-p.y));q.x=p.w-q.x;q.y=p.h-q.y;q.nx=-q.nx;q.ny=-q.ny;
    }
    if(flip){q.x=p.w-q.x;q.y=p.h-q.y;q.nx=-q.nx;q.ny=-q.ny;}
    return q;
}
static inline int CCGTailSteps(CCGTrack p,double turns) {
    double pitch=fmin(2.55,sqrt(1.42*p.r));
    return (int)fmin(CCGMaxTail,fmax(CCGSteps,ceil(turns*p.length/pitch)));
}
static inline double CCGTailWidth(CCGTrack p,double fraction,bool glow) {
    double t=fmax(0.,1.-fraction);
    return (glow?fmin(p.inset-.11/p.scale,p.width*.75+1.1):p.width*.5)*t*(.48+.52*t);
}
static inline double CCGTrail(CCGTrack p) {
    return fmin(.157,158./p.length);
}

// UI and animation indices are compact. The stored IDs were published in
// 1.2.6-46. Never recycle 4 or 7, even when the list is reordered.
enum { CCGWhite, CCGAudi, CCGAurora, CCGTwin, CCGMeteors,
       CCGTide, CCGSakura, CCGStyleCount };
enum { CCGStoredLimit=9 };
static inline int CCGStyleID(double n) {
    return isfinite(n) && n>=0 && n<CCGStyleCount && n==floor(n)?(int)n:CCGWhite;
}
static inline int CCGStoredStyle(int index) {
    static const unsigned char ids[CCGStyleCount]={0,1,2,3,5,6,8};
    return ids[CCGStyleID(index)];
}
static inline int CCGDecodeStyle(double stored) {
    for (int i=0;i<CCGStyleCount;i++) if (stored==CCGStoredStyle(i)) return i;
    return CCGWhite;
}
static inline double CCGLap(CCGTrack p,int style) {
    static const double speeds[CCGStyleCount]={1.08,1.42,1.68,1.29,1.64,1.40,1.94};
    return p.period*speeds[CCGStyleID(style)];
}
static inline double CCGCenter(CCGTrack p) {return p.x*.5/p.length;}
static inline CCGPoint CCGShiftFrom(CCGTrack p,CCGPoint a,double inward) {
    double d=fmax(.38-p.inset,fmin(inward,fmax(0.,p.r-fmax(.5,p.width*.40))));
    a.x-=d*a.nx;a.y-=d*a.ny;
    return a;
}
static inline CCGPoint CCGShift(CCGTrack p,double u,double inward) {
    return CCGShiftFrom(p,CCGAt(p,u),inward);
}
static inline double CCGWave(double u,double cycle,int index) {
    double a=6.283185307179586*u,t=6.283185307179586*cycle;
    return index?1.04+.97*cos(2*a+t+.36*sin(a+t)):.26+.26*sin(3*a-2*t+.5*sin(t+a));
}
static inline double CCGDrift(double t) { return t-.064*sin(6.283185307179586*t); }
static inline double CCGPetalRadius(CCGTrack p){
    return fmin(fmin(p.w,p.h)*.20,3.72+.39*p.width);
}
static inline int CCGFlowers(CCGTrack p) {
    return (int)fmax(3,fmin(8,round(p.length/147.)));
}
static inline double CCGWakeLength(CCGTrack p,bool shortTail) {
    return shortTail?fmin(.145,89./p.length):fmin(.268,154./p.length);
}
static inline double CCGTideTrail(int layer) {
    static const double sizes[]={.43,.295,.175,.055};
    return sizes[layer];
}
static inline double CCGTideFade(double u) {
    double a=fmin(1.,fmax(0.,fmin(u,1.-u)*7.));
    return a*a*(3.-2.*a);
}
// Closed, tapered silhouettes keep the colour, haze and glint aligned
// around corners. A constant-width outline would leave a blunt trailing tip.
static inline double CCGWakeHalf(CCGTrack p,double u,bool shortTail,int layer) {
    double v=fmax(0.,1.-u);
    double w=layer==0?fmin(p.inset-.14/p.scale,p.width*(shortTail?.90:1.18)+.48):
             layer==1?p.width*(shortTail?.38:.50):p.width*.234;
    return w*v*(.57+.43*v);
}
static inline double CCGCrest(double t) {return fmin(1.,1.43*CCGDrift(t));}
static inline double CCGFoam(double t) {
    double d=fmin(t,1.-1.43*CCGDrift(t));
    double v=fmax(0.,fmin(1.,d*10.));
    return v*v*(3.-2.*v);
}

// Larger ornaments have their own clearance, independent of the thin rim.
// A parallel path with a finite radius prevents pinching at square corners.
static inline CCGTrack CCGInnerTrack(CCGTrack p,double clearance,CCGArc *storage) {
    if(clearance<=p.inset)return p;
    const CCGArc *old=p.arc;
    double shift=clearance-p.inset;
    p.arc=NULL;p.inset=clearance;p.r=fmax(fmax(1.55,(p.w+p.h)/242.),p.radius-clearance);
    p.x=fmax(0.,p.w-2*(clearance+p.r));p.y=fmax(0.,p.h-2*(clearance+p.r));
    p.quarter=p.r*1.5707963267948966;CCGMeasure(&p);
    if(!old||!storage||p.radius-clearance<3.8)return p;
    for(int i=0;i<=CCGKnots;i++) {
        CCGPoint q=old->knots[i];
        q.x=fmax(p.inset,q.x-shift*q.nx);q.y=fmax(p.inset,q.y-shift*q.ny);
        if(i){
            CCGPoint b=storage->knots[i-1];
            if(q.x>b.x+.03||q.y<b.y-.03)return p;
            storage->length[i]=storage->length[i-1]+hypot(q.x-b.x,q.y-b.y);
        }else storage->length[0]=0;
        storage->knots[i]=q;
    }
    CCGUseArc(&p,storage);return p;
}
static inline CCGPoint CCGOrnament(CCGTrack p,double turns,double clearance) {
    if(clearance<=p.inset)return CCGAt(p,turns);
    CCGArc arc;
    CCGTrack inner=CCGInnerTrack(p,clearance,&arc);
    return CCGAt(inner,turns-CCGCenter(p)+CCGCenter(inner));
}
static inline double CCGFlowerClearance(CCGTrack p) {
    return CCGPetalRadius(p)*1.025+.24+1./p.scale;
}
static inline double CCGStarSize(CCGTrack p,bool twin,bool fast) {
    return fmin(p.inset-.1/p.scale,twin?p.dot:fast?p.dot*.74:p.dot*.93);
}
static inline double CCGStarClearance(CCGTrack p) {
    return p.inset+.38*p.width+.32;
}
static inline double CCGStarRay(CCGTrack p,bool twin,bool fast) {
    double limit=CCGStarClearance(p)-.18/p.scale;
    return limit*(twin?1./1.22:fast?.74:.97);
}
