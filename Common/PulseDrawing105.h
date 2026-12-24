#pragma once
#include "Pulse105.h"

static inline void CCDot105(CGMutablePathRef p,double x,double y,double r) {
    CGPathAddEllipseInRect(p,NULL,CGRectMake(x-r,y-r,2*r,2*r));
}
static inline void CCStick105(CGMutablePathRef p,double x,double y,double w,double h) {
    double r=fmin(w,h)*.49;
    CGPathAddRoundedRect(p,NULL,CGRectMake(x-w*.5,y,w,h),r,r);
}
static inline void CCPath105(CGMutablePathRef p,int style,CCPulse105 *s,const double *bars,
                             const double *limits,unsigned n,double width,BOOL paced) {
    // One compound mask. Stay below the album and source badge.
    double cap=32;
    for(unsigned i=0;i<n;i++) if(limits[i]>0) cap=fmin(cap,limits[i]);
    double w=fmax(1,width-4),drive=fmax(s->kick,.65*s->snap);
    if(width<24) { CGPathAddRect(p,NULL,CGRectMake(0,31,width,1));return; }
    if(style==5) {
        for(unsigned i=0;i<n;i++) {
            double x=width*.5+6*(i-(n-1)*.5);
            double h=cap*fmin(1,sqrt(bars[i]/32)*(.92+.38*drive));
            double axis=32-.38*cap;
            CCStick105(p,x,axis-.62*h,3.8,.62*h);
            double b=.32*h;
            if(b>1) CCStick105(p,x,axis+1,2.3,b);
        }
        return;
    }
    if(cap<4) { CGPathAddRect(p,NULL,CGRectMake(2,31,w,1));return; }
    double mid=32-cap*.5,scale=cap/32;
    if(style==1) {
        unsigned count=2*n-1;
        for(unsigned j=0;j<count;j++) {
            double u=(j+.5)/count,d=fabs(2*u-1),wave=0;
            for(int k=0;k<3;k++) {
                double z=(s->clock-s->hit[k]-.32*d)/.075;
                if(fabs(z)<3) wave=fmax(wave,s->amplitude[k]*exp(-z*z));
            }
            double h=scale*(1+wave*(10.5-2*d)+.13*bars[(unsigned)(d*(n-1))]);
            CCStick105(p,2+u*w,mid-h,2.15,2*h);
        }
    } else if(style==2) {
        uint32_t seed=s->serial+41;
        for(int line=0;line<2;line++) {
            CGMutablePathRef bolt=CGPathCreateMutable();
            double coarse=0;
            for(unsigned i=0;i<=3*n;i++) {
                double u=(double)i/(3*n),x=2+w*u;
                seed=1664525u*seed+1013904223u;
                double noise=(seed>>16)/32768.-1;
                if(i%5==0) coarse=noise;
                double y=mid+scale*(sin(19*u-7*s->clock)*2+
                    (coarse*7+noise*4)*(.16+.84*drive)*sin(M_PI*u)+line*2*sin(31*u+s->clock*5));
                if(!i) CGPathMoveToPoint(bolt,NULL,x,y);
                else CGPathAddLineToPoint(bolt,NULL,x,y);
                if(!line && i%15==7 && drive>.2 && x+8<width) {
                    CGPathAddLineToPoint(bolt,NULL,x+4,y*.6+mid*.4);
                    CGPathAddLineToPoint(bolt,NULL,x+8,mid+noise*cap*.43);
                    CGPathMoveToPoint(bolt,NULL,x,y);
                }
            }
            CGPathRef ink=CGPathCreateCopyByStrokingPath(bolt,NULL,line?.95:1.85,kCGLineCapRound,kCGLineJoinRound,1);
            CGPathAddPath(p,NULL,ink);CGPathRelease(ink);CGPathRelease(bolt);
        }
    } else if(style==3) {
        int side=w>238?3:w>145?2:1;
        double cell=w/(2*side+1);
        for(int j=-side;j<=side;j++) {
            double x=width*.5+j*cell;
            double r=fmin(cell*.42,cap*.43)*(.62+.26*s->kick+.12*bars[abs(j)*(n-1)/4]/32)*(1-.14*abs(j));
            CCDot105(p,x,mid,r*.48);
            for(int k=0;k<2;k++) for(int i=0;i<12;i++) {
                double a=s->angle+j+k*M_PI-i*.18;
                CCDot105(p,x+r*cos(a),mid+r*sin(a),fmin(cap*.07,(1.45-.085*i)*(.9+.3*s->snap)));
            }
        }
    } else {
        unsigned steps=paced?22:36;
        for(unsigned j=1;j<=steps;j++) {
            double u=(double)j/steps,z=scale*(2+8*drive+.13*bars[j*(n-1)/steps])*sin(M_PI*u);
            for(int k=0;k<6;k+=paced?2:1) {
                double y=mid+z*cos(.4*k+5*u-4*s->clock);
                for(int sign=-1;sign<=1;sign+=2)
                    CCDot105(p,width*.5+sign*u*w*.5,y,(.78+.42*drive)+.32*(k==0));
            }
        }
        CCDot105(p,width*.5,mid,scale*(1.6+3*s->kick));
    }
}
