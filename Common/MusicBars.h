#pragma once
#include <math.h>
#include <stdbool.h>
#include <stdint.h>
#include <string.h>
#include "../MusicPlus/AlbumSignal.h"

// Coordinates are in the 1080-wide approved preview's local artwork space.
// All oscillator inputs are normalized audio magnitudes, not a timer.
enum { MBNone, MBMinis, MBOrbit, MBMoon, MBLotus, MBKoi, MBGalaxy, MBAurora, MBStarWing, MBTwinOrbit, MBMystic, MBModeCount, MBStoredMax=MBModeCount+2 };
enum { MBBands=48, MBMaxSparks=50 };
#define MBPi 3.14159265358979323846
#define MBTau (2.*MBPi)
typedef struct { float v[MBBands]; double rms; } MBInput;
typedef struct {
    double age,life,a,b,r,power;
    unsigned index,shape;
} MBSpark;
typedef struct {
    double cycle,gain,bed,transient,drive,shimmer;
    float recent[MBBands];
    bool still;
} MBMysticState101;
typedef struct {
    double v[MBBands],bass,energy,time,last,previous;
    unsigned serial,limit,mode;
    bool compact,light,reverse100;
    double phase;
    MBSpark sparks[MBMaxSparks];
    MBMysticState101 mystic;
} MBScene;
typedef struct { double r,g,b; } MBColor;
typedef struct {
    void *ctx;
    void (*stroke)(void *,double,double,double,double,double,MBColor,double);
    void (*spark)(void *,double,double,double,MBColor,double,double,unsigned);
} MBPaint;
static inline double MBClamp(double x){ return x>0 ? (x<1 ? x:1) : 0; }
static inline double MBEase(double x){ x=MBClamp(x);return x*x*(3-2*x); }
static inline double MBOrbitAdvance94(double phase,double velocity,double dt){
    return fmod(phase+velocity*fmin(.1,fmax(0,dt)),MBTau);
}
static inline unsigned MBStyle(double n){
    // Stored IDs 1..3 are retired. Preserve 4 and 5 from build 93.
    return n>=4 && n<=MBStoredMax && floor(n)==n ? (unsigned)n-3:0;
}
static inline unsigned MBStored(unsigned mode) {
    return mode>0 && mode<MBModeCount ? mode+3:0;
}
static inline double MBUnit(unsigned x){
    x^=x>>16; x*=0x7feb352dU; x^=x>>15; x*=0x846ca68bU; x^=x>>16;
    return (x+.5)/4294967296.;
}
static inline bool MBUsesOrbit(unsigned mode){return mode==MBOrbit || mode==MBTwinOrbit || mode==MBMystic;}
static inline double MBRadius(unsigned mode){return mode>=MBMoon && !MBUsesOrbit(mode)?164:206;}
static inline double MBRange(unsigned mode) {
    static const double r[]={0,392,476,520,562,530,513,496,642,476,484};
    return mode<MBModeCount?r[mode]:0;
}
static inline double MBDisc(double side,double size,double room,unsigned mode,bool zoom){
    if(!mode || mode>=MBModeCount || !(room>0))return size;
    // Keep the native slot whenever possible. On very tight layouts,
    // reserve the outer 24% of the radius for ornament even at peak zoom.
    double peak=zoom?1.22:1.056;
    // Keep the centre readable when the new double halo closes around it.
    double span=mode==MBMystic?1.10:1.52;
    return fmin(fmin(side,size),span*room/peak);
}
static inline MBColor MBHex(unsigned n){
    return (MBColor){((n>>16)&255)/255.,((n>>8)&255)/255.,(n&255)/255.};
}
static inline MBColor MBMix(MBColor c,MBColor d,double u) {
    u=MBClamp(u);
    return (MBColor){c.r+(d.r-c.r)*u,c.g+(d.g-c.g)*u,c.b+(d.b-c.b)*u};
}
static inline MBColor MBPalette(unsigned mode,double x){
    static const unsigned colors[MBModeCount][3]={{0,0,0},
      {0x79ffcc,0x88eaff,0xe0b0ff},{0x69edff,0xa9a0ff,0xff89db},
      {0x67f9ff,0xeadaff,0xac72ff},{0x66ecff,0xff97d7,0xede0ff},
      {0x74ffdd,0xab9eff,0xff97d7},{0xec75ff,0x72dfff,0x988aff},
      {0x73ffd7,0x5bcbff,0xf0a5ff},{0x91faff,0x738eff,0xf6a2ff},
      {0x53e5ff,0xb29bff,0xff7bbd},{0x64fff2,0x8763ff,0xff99fc}};
    unsigned j=x<.5?0:1;
    const unsigned *c=colors[mode<MBModeCount?mode:0];
    return MBMix(MBHex(c[j]),MBHex(c[j+1]),2*x-j);
}
static inline double MBAttack(double prev,double val,double up,double down,double steps){
    double rate=val>prev?up:down;
    double n=fabs(steps-1)<.002?rate:1-pow(1-rate,steps);
    double result=prev+(val-prev)*n;
    return result<.0000001?0:result;
}
static inline double MBSample(const MBScene *s,double x){
    double u=MBClamp(x)*47;
    unsigned i=(unsigned)u;
    double a=fmin(1,s->v[i]);
    return i>=47?a:a+(fmin(1,s->v[i+1])-a)*(u-i);
}
static inline double MBStrength(const MBScene *s,double x){
    return MBClamp(.7*MBSample(s,.49*x)+.15*MBSample(s,.51+.49*x)+.31*s->bass*(1.-.6*x)+.12*s->energy);
}
static inline void MBReset(MBScene *s,unsigned style,unsigned limit){
    memset(s,0,sizeof(*s));
    s->mode=style<MBModeCount?style:0;
    s->limit=limit>50?50:limit;
}
// Gaussian, sigma 0.65, reflected boundaries, same as bars-preview/profile.py.
static inline unsigned MBReflect(int i){
    if(i<0)i=-1-i;
    if(i>=MBBands)i=2*MBBands-1-i;
    return (unsigned)i;
}
#include "MysticSignal101.h"
static inline void MBUpdate(MBScene *s,const MBInput *in,double dt,double level) {
    if (!s->mode || !s->limit) return;
    dt=(dt>0 && dt<=.1)?dt:1./60.;
    double steps=dt*60.,low=0,sum=0;
    static const double weight[]={0.6134643483358452,0.1878587212998125,0.005394577810183146,1.4526722081788147e-05};
    // Clamp each band once, then mirror the three samples on each end.
    // The kernel and summation order stay identical even at DC and Nyquist.
    double padded[MBBands+6],*v=padded+3;
    for(int i=0;i<MBBands;i++) v[i]=MBClamp(in->v[i]);
    for(int i=0;i<3;i++) {
        v[-1-i]=v[i];
        v[MBBands+i]=v[MBBands-1-i];
    }
    for(int i=0;i<MBBands;i++) {
        double x=weight[0]*v[i];
        for(int j=1;j<=3;j++)
            x+=weight[j]*(v[i-j]+v[i+j]);
        if(i<3)low+=x;
        sum+=x;
        // Keep the unclipped envelope in the state. Only clip its displayed value.
        double prev=s->v[i]/1.23;
        s->v[i]=1.23*MBAttack(prev,pow(x,.73),.74,.17-.05*i/47.,steps);
    }
    low/=3;
    // A 64 mixer or a waveform provider may have spectrum but no RMS field.
    double energy=in->rms>=0?MBClamp((in->rms-.042)/.22):MBClamp(.44*low+1.4*sum/MBBands);
    double hit=in->rms>=0?MBClamp(.6*(low-.1)/.55+.4*(in->rms-.09)/.23):MBClamp(.72*low+.28*energy);
    s->bass=MBAttack(s->bass,hit,.78,.16,steps);
    s->energy=MBAttack(s->energy,energy,.75,.18,steps);
    if(s->mode==MBMystic) MBMysticListen101(&s->mystic,in,dt,level);
    s->time+=dt;
    unsigned spawn=CCPMSparkBudget(s->limit,level,s->previous,s->time-s->last,s->serial==0);
    s->previous=level;
    for(unsigned j=0;j<s->limit;j++){
        MBSpark *q=s->sparks+j;
        if(q->life>0){ q->age+=dt;if(q->age>=q->life)q->life=0; }
        if(!q->life && spawn){
            unsigned i=++s->serial;
            double b=MBUnit(i*11+20);
            *q=(MBSpark){0,1.9+1.4*b,MBUnit(i*11+17),b,MBUnit(i*11+3),
                         MBClamp(level),i,(unsigned)(MBUnit(i*11+5)*4)};
            s->last=s->time;
            --spawn;
        }
    }
}
static inline void MBLine(MBPaint p,double x,double y,double u,double v,double w,MBColor c,double a){
    if(a>.002)p.stroke(p.ctx,x,y,u,v,w,c,MBClamp(a));
}
static inline void MBDot(MBPaint p,double x,double y,double r,MBColor c,double a){
    MBLine(p,x,y,x,y,2*r,c,a);
}
static inline void MBMinisDraw(const MBScene *s,MBPaint p){
    for(int j=0;j<14;j++){
        double t=s->time,ang=MBTau*(j+.36)/14+.045*sin(t*1.45+j);
        double v=fmod(t*(.28+.075*MBUnit(40+j))+MBUnit(715+j),1.);
        double r=246+v*96+17*sin(j*18.1)+s->bass*10;
        double x=r*cos(ang),y=r*sin(ang)*.91;
        double alpha=.18+.82*MBEase(v/.13)*MBEase((1.-v)/.26);
        double size=.75+.4*MBUnit(254+j)+.12*s->bass;
        MBColor co=MBPalette(MBMinis,.5+.5*sin(j*.93+t*.75));
        double tilt=.17*sin(j*2.+t*1.4),cs=cos(tilt)*size,sn=sin(tilt)*size;
        for(int k=-2;k<=2;k++){
            double val=MBClamp(.72*fmin(1,s->v[(j*5+k+100)%23])+.51*s->bass+.15*s->energy);
            double h=3+(24-6*fabs((double)k))*(.26+.82*val);
            double xx=x+10*k*cs,yy=y+10*k*sn;
            MBLine(p,xx+h*sn,yy-h*cs,xx-h*sn,yy+h*cs,5.8*size,MBMix(co,MBHex(0xfffbff),.27),alpha);
        }
    }
}
// The two continuous rails have one width and color each. A painter
// capable of connected paths can issue a single stroke per rail.
enum { MBRailSegments=48 };
typedef struct {double x,y;} MBRailPoint;
typedef void (*MBRailPaint)(void *,const MBRailPoint *,double,MBColor,double);
static inline void MBOrbitDraw(const MBScene *s,MBPaint p,int side,MBRailPaint rail){
    const double cs=cos(s->phase-.275),sn=sin(s->phase-.275);
    const double rx=403,ry=112+10*s->bass,t=s->time;
    for(int k=0;k<=1;k++){
        MBRailPoint points[MBRailSegments+1];
        const MBColor ink=MBPalette(MBOrbit,0);
        double width=k?1.8:2.5,alpha=k?.45:.9;
        for(int i=0;i<=MBRailSegments;i++){
            double a=i*MBPi/MBRailSegments,x=(rx+16*k)*cos(a),y=side*(ry+k*14)*sin(a);
            points[i]=(MBRailPoint){x*cs-y*sn,x*sn+y*cs};
        }
        if (rail) rail(p.ctx,points,width,ink,alpha);
        else for (int i=1;i<=MBRailSegments;i++)
            MBLine(p,points[i-1].x,points[i-1].y,points[i].x,points[i].y,width,ink,alpha);
    }
    for(int i=-26;i<=26;i++){
        double q=i/26.5,x=rx*q,y=side*ry*sqrt(1-q*q);
        double u=fabs(q),value=MBStrength(s,MBClamp(.02+.8*u+.115*sin(i*1.55+t*.56)));
        double h=(9+(1.-.72*u*u)*51*value)*(.79+.23*sin(i*.52-t*2.9));
        MBColor ink=MBPalette(MBOrbit,.5+.48*sin(q*2.5+t*.75));
        double xx=cs*x-sn*y,yy=sn*x+cs*y;
        double a=xx+sn*h,b=yy-cs*h,c=xx-sn*h,d=yy+cs*h;
        MBLine(p,a,b,c,d,17,MBHex(0x311443),.41);
        MBLine(p,a,b,c,d,14,ink,.34);
        MBLine(p,a,b,c,d,8.5,MBMix(ink,MBHex(0xfffbff),.24),.99);
        MBDot(p,xx,yy,2.65,MBHex(0xfffbff),.86);
    }
    for(int j=0;j<4;j++){
        double a=t*1.48+MBPi*.5*j;

        double x=(rx+16)*cos(a),y=(ry+14)*sin(a);
        MBColor tint=MBPalette(MBOrbit,.5+.5*cos(a));
        for(int n=1;n<=18;n++){
            double b=a-.026*n,u=(rx+16)*cos(b),v=(ry+14)*sin(b),fade=1.-n/19.;
            if ((sin(b)<0?-1:1)==side) MBDot(p,u*cs-v*sn,u*sn+v*cs,4.8*fade,tint,.86*fade);
        }
        if((sin(a)<0?-1:1)!=side)continue;
        p.spark(p.ctx,x*cs-y*sn,x*sn+y*cs,15+5*s->bass,tint,.98,a*.14,4);
    }
}
static inline void MBSparksDraw(const MBScene *s,MBPaint p){
    for(unsigned j=0;j<s->limit;j++){
        const MBSpark *q=s->sparks+j;
        if(q->life<=0)continue;
        double age=q->age,b=q->b,a=q->a,r=q->r,speed=q->power;
        double u=age/q->life,angle=a*MBTau,rad=230+age*(33+46*b+25*speed);
        double x=cos(angle)*rad,y=sin(angle)*rad,spin=MBTau*r+age*(a-.5)*1.4;
        if(s->mode==MBMinis){x+=sin(age*2+angle)*20;y-=age*23;}
        if(s->mode==MBOrbit){
            double aa=MBTau*a+age*.28,xx=(360+age*49)*cos(aa),yy=(149+age*54)*sin(aa);
            double tilt=s->phase-.275;
            x=xx*cos(tilt)-yy*sin(tilt);y=xx*sin(tilt)+yy*cos(tilt);
        }
        double room=MBRange(s->mode);
        double alpha=(.35+.65*MBEase(u/.13))*MBEase((q->life-age)/.76)*
            MBEase((fmin(356,room-12)-fabs(y))/55)*MBEase((room-12-fabs(x))/55)*(.82+.18*s->energy);
        if(alpha>.01)p.spark(p.ctx,x,y,(.72+.48*u)*(6+8*r),
                    MBPalette(s->mode,.5+.5*sin(s->time*1.1+a*MBTau)),alpha,spin,q->shape);
    }
}
#include "Celestial94.h"
#include "TwinOrbit100.h"
#include "MysticOrbit101.h"
static inline void MBDrawWithRails(const MBScene *s,MBPaint p,bool behind,MBRailPaint rail){
    if(s->mode==MBMystic){
        MBMysticDraw101(s,p,behind,rail);
        if(!behind) MBSparksDraw(s,p);
        return;
    }
    if(behind){
        if(s->mode==MBOrbit)MBOrbitDraw(s,p,-1,rail);
        else if(s->mode==MBTwinOrbit)MBTwinOrbitDraw100(s,p,-1,rail);
        return;
    }
    switch(s->mode){
        case MBMinis: MBMinisDraw(s,p);break;
        case MBOrbit: MBOrbitDraw(s,p,1,rail);break;
        case MBTwinOrbit: MBTwinOrbitDraw100(s,p,1,rail);break;
        default:if(s->mode<MBMoon || s->mode>=MBModeCount)return;MBCelestial(s,p,rail);break;
    }
    MBSparksDraw(s,p);
}

static inline void MBDraw(const MBScene *s,MBPaint p,bool behind){
    MBDrawWithRails(s,p,behind,NULL);
}

// Apply a radial fit, never squash individual X/Y coordinates. Concentric
// circles stay circular and the two halves of the orbit stay aligned.
typedef struct {double core,scale,limit;} MBContour;
static inline MBContour MBContourFit(unsigned style,double radius) {
    if (!style || style>=MBModeCount || !(radius>0)) return (MBContour){0};
    double range=MBRange(style);
    double core=MBUsesOrbit(style)?0:fmin(radius*.79,MBRadius(style));
    // Reclaim 6% of the old empty artboard margin. The last few stars
    // remain bounded by the same safe drawing radius.
    double scale=fmin(1.08,(radius-core)/(.94*range-core));
    return (MBContour){core,scale,radius};
}
static inline double MBContourPoint(MBContour c,double p) {
    if (!c.limit || fabs(p)<=c.core) return p;
    return copysign(fmin(c.limit,c.core+(fabs(p)-c.core)*c.scale),p);
}
static inline void MBProject95(MBContour c,double *x,double *y) {
    double r2=(*x)*(*x)+(*y)*(*y);
    if (!c.limit || r2<=c.core*c.core) return;
    double r=sqrt(r2);
    double k=MBContourPoint(c,r)/r;
    *x*=k;*y*=k;
}
static inline double MBWeight95(MBContour c,unsigned style) {
    if (!c.limit) return 1;
    // Keep fine lines legible. Dots, fish and orbit bars must still fit
    // between the image and the outside of the reserved disc.
    return fmin(1.08,1.12*(.52*c.scale+.48*fmin(1.08,c.limit/MBRange(style))));
}
