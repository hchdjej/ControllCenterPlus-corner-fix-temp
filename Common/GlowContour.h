#pragma once
#include "GlowGeometry.h"
#include <stdint.h>
#include <stdlib.h>

// Read a tiny RGBA image of an isolated, uniformly filled corner. Sampling
// diagonally avoids the near-vertical slope at either end of the turn.
static inline double CCGAlpha(const uint8_t *image,int side,int stride,double x,double y) {
    x=fmax(0.,fmin(side-1.001,x-.5));y=fmax(0.,fmin(side-1.001,y-.5));
    int i=(int)x,j=(int)y;
    double s=x-i,t=y-j;
    const uint8_t *a=image+j*stride+i*4+3,*b=a+stride;
    return (a[0]*(1-s)+a[4]*s)*(1-t)+(b[0]*(1-s)+b[4]*s)*t;
}
static inline bool CCGReadContour(CCGTrack p,const uint8_t *rgba,int side,int stride,double res,CCGArc *out){
    if(!rgba||!out||side<16||side>512||stride<side*4||stride>4096||
       !isfinite(res)||res<2||res>8||!p.samples||p.r<3.8||p.radius>62)return false;
    double ex=fmin(p.w*.5,p.radius*1.72),ey=fmin(p.h*.5,p.radius*1.72);
    if(fmax(ex,ey)*res>side-1 || CCGAlpha(rgba,side,stride,0,0)>60 ||
       CCGAlpha(rgba,side,stride,ex*res,ey*res)<240)return false;
    double raw[CCGKnots+1];
    CCGPoint edge[CCGKnots+1];
    double step=(ex+ey)/CCGKnots;
    for (int i=0;i<=CCGKnots;i++){
        double diff=ex-i*step;
        double x=fmax(diff,0.),y=fmax(-diff,0.);
        double lo=0.,hi=fmin(ex-x,ey-y);
        for(int k=0;k<13;k++){
            double mid=(lo+hi)*.5;
            if(CCGAlpha(rgba,side,stride,(x+mid)*res,(y+mid)*res)<127.5)lo=mid;
            else hi=mid;
        }
        raw[i]=(lo+hi)*.5;
        if(fabs(diff)<=step*.50 && (raw[i]<p.radius*.07||raw[i]>p.radius*.57))return false;
    }
    // Smooth only the sampling noise. Average x+y, never the normalised
    // distance from the diagonal (which has a cusp at the bisector).
    for(int i=0;i<=CCGKnots;i++){
        double z=0.,diff=ex-i*step;
        for(int j=-2;j<=2;j++){
            int k=i+j;
            double midpoint=fabs(ex-step*k)*.5+((k>0&&k<CCGKnots)?raw[k]:0.);
            z+=midpoint*(j==0?6:(abs(j)==1?4:1));
        }
        edge[i]=(CCGPoint){z/16.+.5*diff,z/16.-.5*diff,0,0};
    }
    edge[0]=(CCGPoint){ex,0,0,0};edge[CCGKnots]=(CCGPoint){0,ey,0,0};
    for(int i=0;i<=CCGKnots;i++){
        int a=i>1?i-2:0,b=i<CCGKnots-1?i+2:CCGKnots;
        double nx=fmin(0.,edge[a].y-edge[b].y),ny=fmin(0.,edge[b].x-edge[a].x);
        if(i==0){nx=0;ny=-1;}else if(i==CCGKnots){nx=-1;ny=0;}
        double n=hypot(nx,ny);
        if(n<1e-6)return false;
        nx/=n;ny/=n;
        CCGPoint point={fmax(p.inset,edge[i].x-nx*p.inset),
                        fmax(p.inset,edge[i].y-ny*p.inset),nx,ny};
        if(i){
            CCGPoint prev=out->knots[i-1];
            if(point.x>prev.x+.04||point.y<prev.y-.04)return false;
            point.x=fmin(point.x,prev.x);point.y=fmax(point.y,prev.y);
            double ds=hypot(point.x-prev.x,point.y-prev.y);
            if(ds<.005||ds>step*1.7)return false;
            out->length[i]=out->length[i-1]+ds;
        }else out->length[0]=0;
        out->knots[i]=point;
    }
    return true;
}
