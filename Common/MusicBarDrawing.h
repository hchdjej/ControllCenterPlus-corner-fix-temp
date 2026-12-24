#pragma once
#import <UIKit/UIKit.h>
#include "MusicBars.h"

// A broad halo and its narrow core often share one path. Only reuse
// points within this paint pass, where the transform and fit are fixed.
// Match the values, never the caller's reusable stack address.
typedef struct {
    bool ready;
    MBRailPoint raw[MBRailSegments+1];
    CGPoint fitted[MBRailSegments+1];
} MBRailCache119;
typedef struct {
    CGContextRef g;
    double pixel;
    double opacity;
    MBColor particle;
    double particleAlpha;
    bool custom;
    MBContour contour;
    double weight;
    MBRailCache119 *rail;
} MBGraphics;

static inline void MBRailCG(void *ctx,const MBRailPoint *points,double width,MBColor color,double alpha) {
    MBGraphics *b=ctx;
    CGContextRef g=b->g;
    if (b->contour.limit) width*=b->weight;
    CGContextSetRGBStrokeColor(g,color.r,color.g,color.b,alpha*b->opacity);
    CGContextSetLineWidth(g,fmax(b->pixel*.94,width));
    MBRailCache119 *cache=b->rail;
    if (!cache->ready || memcmp(cache->raw,points,sizeof(cache->raw))) {
        memcpy(cache->raw,points,sizeof(cache->raw));
        for (unsigned i=0;i<=MBRailSegments;i++) {
            double x=points[i].x,y=points[i].y;
            MBProject95(b->contour,&x,&y);
            cache->fitted[i]=CGPointMake(x,y);
        }
        cache->ready=true;
    }
    CGContextBeginPath(g);
    CGContextAddLines(g,cache->fitted,MBRailSegments+1);
    CGContextStrokePath(g);
}

static inline void MBStrokeCG(void *ctx,double x,double y,double u,double v,double width,
                              MBColor color,double alpha) {
    MBGraphics *b=ctx;
    CGContextRef g=b->g;
    if (b->contour.limit) {
        bool dot=x==u && y==v;
        MBProject95(b->contour,&x,&y);
        if (dot) { u=x;v=y; }
        else MBProject95(b->contour,&u,&v);
        width*=b->weight;
    }
    if(x==u && y==v) {
        double r=fmax(b->pixel*.5,width*.5);
        CGContextSetRGBFillColor(g,color.r,color.g,color.b,alpha*b->opacity);
        CGContextFillEllipseInRect(g,CGRectMake(x-r,y-r,r*2,r*2));
    }else{
        CGContextSetRGBStrokeColor(g,color.r,color.g,color.b,alpha*b->opacity);
        CGContextSetLineWidth(g,fmax(b->pixel*.94,width));
        CGContextMoveToPoint(g,x,y);
        CGContextAddLineToPoint(g,u,v);
        CGContextStrokePath(g);
    }
}
static inline void MBSparkCG(void *ctx,double x,double y,double radius,MBColor color,
                             double alpha,double spin,unsigned shape) {
    MBGraphics *b=ctx;
    CGContextRef g=b->g;
    if (b->contour.limit) {
        MBProject95(b->contour,&x,&y);
        radius*=b->weight;
    }
    if(shape==4) shape=1; // two orbit highlights per half use the bar palette
    else if(b->custom) {color=b->particle;alpha*=b->particleAlpha;}
    alpha*=b->opacity;
    double r=fmax(radius,b->pixel*.92);
    CGContextSetRGBFillColor(g,color.r,color.g,color.b,alpha*.14);
    CGContextFillEllipseInRect(g,CGRectMake(x-r*1.65,y-r*1.65,3.3*r,3.3*r));
    MBColor ink=MBMix(color,MBHex(0xfffbff),.33);
    CGContextSetRGBFillColor(g,ink.r,ink.g,ink.b,alpha);
    if(!shape){
        CGContextFillEllipseInRect(g,CGRectMake(x-r*.57,y-r*.57,1.14*r,1.14*r));
        return;
    }
    unsigned n=shape==1?8:shape==2?4:3;
    double cs=cos(spin),sn=sin(spin);
    for(unsigned i=0;i<n;i++){
        double a=MBTau*i/n;
        double rad=shape==1 && i%2?r*.27:r;
        double dx=rad*cos(a),dy=rad*sin(a)*(shape==1?1.28:1);
        double px=x+cs*dx-sn*dy,py=y+cs*dy+sn*dx;
        if(i) CGContextAddLineToPoint(g,px,py);
        else CGContextMoveToPoint(g,px,py);
    }
    CGContextClosePath(g);
    if (shape==1) CGContextFillPath(g);
    else{
        CGContextSetRGBStrokeColor(g,ink.r,ink.g,ink.b,alpha);
        CGContextSetLineWidth(g,fmax(b->pixel*.8,r*.29));
        CGContextStrokePath(g);
    }
}
// The ambient and foreground layers are transparent, centered and non-interactive.
// One CGContext pass per face; no per-bar UIView, timers or off-screen textures.
static inline void MBPaintScene(CGContextRef g,CGRect bounds,const MBScene *s,bool rear,
                                double scale,double opacity,const MBColor *ink,double alpha,double space) {
    if(!g || !s->mode || !(scale>0) || !(opacity>0))return;
    CGContextSaveGState(g);
    CGContextTranslateCTM(g,CGRectGetMidX(bounds),CGRectGetMidY(bounds));
    CGContextScaleCTM(g,scale,scale);
    CGContextSetLineCap(g,kCGLineCapRound);
    CGContextSetLineJoin(g,kCGLineJoinRound);
    double pixel=1/fmax(.0001,CGRectGetWidth(CGContextConvertRectToDeviceSpace(g,CGRectMake(0,0,1,1))));
    MBRailCache119 cache;
    cache.ready=false;
    MBGraphics b={g,pixel,opacity,ink?*ink:MBHex(0),alpha,ink!=NULL,MBContourFit(s->mode,space/scale),1,&cache};
    b.weight=MBWeight95(b.contour,s->mode);
    // Keep the inner filaments behind the disc, even in a compact layout.
    if (!rear && s->mode>=MBMoon && !MBUsesOrbit(s->mode)) {
        double radius=MBRadius(s->mode);
        CGContextBeginPath(g);
        CGContextAddRect(g,CGRectMake(-800,-800,1600,1600));
        CGContextAddEllipseInRect(g,CGRectMake(-radius,-radius,2*radius,2*radius));
        CGContextEOClip(g);
    }
    MBDrawWithRails(s,(MBPaint){&b,MBStrokeCG,MBSparkCG},rear,MBRailCG);
    CGContextRestoreGState(g);
}
