#pragma once
#include "ConnectionGrid.h"

// Both UIKit and the host regression tests use these points. Each surface
// is measured in its own untransformed bounds. Display zoom is applied by
// UIKit to the finished layer tree, never baked into a cached mask.
// The middle row may land at e.g. 199.49999999999997 on a 3x screen.
// Keep both edges on the same side of that half-pixel tie.
static inline double CCPPointToPixel(double point,double scale) {
    return floor(point*scale+0.5000001)/scale;
}
static inline CCRect CCPAlignEdges(CCRect b,double scale) {
    if (!isfinite(scale) || scale<=0) scale=1;
    double x=CCPPointToPixel(b.x,scale),y=CCPPointToPixel(b.y,scale);
    double right=CCPPointToPixel(b.x+b.width,scale);
    double bottom=CCPPointToPixel(b.y+b.height,scale);
    return (CCRect){x,y,right-x,bottom-y};
}
static inline CCRect CCPAlignedBox(CCPGrid grid,int k,double w,double h,double gap,double scale) {
    return CCPAlignEdges(CCPBox(grid,k,w,h,gap),scale);
}
// When iOS has rounded its row and column pitch differently, the inverse
// spacing formula can be off by a few pixels. Use only a compatible, local
// 2x1 sibling as a reference. Never infer a size from an animated frame.
static inline bool CCPMatchesWide(CCPGrid g,double w,double h,double refW,double refH) {
    if (!(refW>0 && refH>0 && w>0 && h>0) || !isfinite(w+h+refW+refH) ||
        g.rows<2 || g.rows>3 || g.columns!=4) return false;
    double gapX=w-2*refW,gapY=(h-g.rows*refH)/(g.rows-1);
    double unit=(w-3*gapX)/4;
    return gapX>=3 && gapY>=3 && gapX<=28 && gapY<=28 &&
        fabs(gapX-gapY)<=2 && fabs(unit-refH)<=2 && refW>=2*refH && refW<=2.55*refH;
}
// Only compare module containers in this grid. A real Focus module is
// preferred to a slider. If there is no wide sibling, a 1x1 also tells
// us the row height and the horizontal pitch. Do not keep a screen-wide
// size cache: rotation and editing can change both between layouts.
typedef struct { double width,height,error; int priority; } CCPReference;
static inline CCPReference CCPConsiderReference(CCPReference best,CCPGrid g,
        double w,double h,double rw,double rh,bool focus,double scale) {
    if (!(rw>0 && rh>0) || !isfinite(w+h+rw+rh)) return best;
    if (!isfinite(scale) || scale<=0) scale=1;
    int priority=focus?3:2;
    if (fabs(rw-rh)<=1./scale+1e-6 && !focus) {
        rw+=(w-rw)/3;
        priority=1;
    }
    if (priority<best.priority || !CCPMatchesWide(g,w,h,rw,rh)) return best;
    double gx=w-2*rw,gy=(h-g.rows*rh)/(g.rows-1);
    double err=fabs(gx-gy)+fabs((w-3*gx)/4-rh);
    // Discard an unrelated resized square rather than borrowing its height.
    if (err>(priority==1?3.:5.)/scale+.001) return best;
    if (priority==best.priority &&
        (err>best.error+1e-6 || (fabs(err-best.error)<=1e-6 &&
         (rw<best.width || (rw==best.width && rh<=best.height))))) return best;
    return (CCPReference){rw,rh,err,priority};
}
static inline CCRect CCPCompactBox(CCPGrid g,int k,double w,double h,double refW,double refH,double scale) {
    if (k<0 || k>=CCPCount || !g.cell[k].w) return (CCRect){0};
    if (g.rows==1) return CCPAlignedBox(g,k,w,h,0,scale);
    if (g.rows<2 || g.rows>3 || g.columns!=4) return (CCRect){0};
    if (!CCPMatchesWide(g,w,h,refW,refH)) {
        // During first presentation the sibling may not exist yet. Solve
        // the pitch directly when square cells fit the native grid. The
        // preview's defensive gap cap can shave pixels off short grids.
        double pitch=(w-h)/(4-g.rows);
        refW=w-2*pitch; refH=w-3*pitch;
        if (!CCPMatchesWide(g,w,h,refW,refH)) return CCPAlignedBox(g,k,w,h,0,scale);
    }
    if (!isfinite(scale) || scale<=0) scale=1;
    // Round the shared metrics only once. Fractional reference widths
    // must not round up in one column and down in the other.
    w=CCPPointToPixel(w,scale); h=CCPPointToPixel(h,scale);
    refW=CCPPointToPixel(refW,scale); refH=CCPPointToPixel(refH,scale);
    CCPCell c=g.cell[k];
    double stepX=(w-refW)/2,stepY=(h-refH)/(g.rows-1);
    return CCPAlignEdges((CCRect){c.x*stepX,c.y*stepY,refW-(2-c.w)*stepX,refH},scale);
}
// B adds 2 points to each dimension of a wide tile. Anchor the outer
// columns, split the growth of a centered tile, and preserve both outer
// rows. Each adjustment is an integer number of points on both 2x and 3x.
// Do this after matching the native layout. Its size remains the baseline.
static inline CCRect CCPOptionBFrame(CCPGrid grid,int k,CCRect b) {
    if (k<0 || k>=CCPCount || grid.rows<2 || grid.rows>3 ||
        grid.cell[k].w!=2 || !(b.height>0 && b.width>0)) return b;
    CCPCell cell=grid.cell[k];
    return (CCRect){b.x-cell.x,b.y-cell.y*(4-grid.rows),b.width+2,b.height+2};
}
// Leave at least two points between wide tiles in a nonstandard tight grid.
// In the editor we have a proportional grid with square units.
static inline CCRect CCPPreviewBFrame(CCPGrid grid,int k,CCRect b) {
    return b.width-2*b.height>=6?CCPOptionBFrame(grid,k,b):b;
}
static inline CCRect CCPCompactBFrame(CCPGrid grid,int k,CCRect b,double w,double h) {
    if (w-2*b.width<6 || h-grid.rows*b.height < (grid.rows==2?6:10)) return b;
    return CCPOptionBFrame(grid,k,b);
}
// All cutouts and their foreground controls consume this exact same set of
// edges, even if a material currently differs from its parent by one pixel.
typedef struct {
    CCRect boxes[CCPCount];
    double width,height,scale;
} CCPCompactLayout;
static inline CCPCompactLayout CCPResolveLayout(CCPGrid grid,double w,double h,
        CCPReference ref,double scale) {
    if (!isfinite(scale) || scale<=0) scale=1;
    CCPCompactLayout result={.width=w,.height=h,.scale=scale};
    for (int i=0;i<CCPCount;i++) {
        CCRect base=CCPCompactBox(grid,i,w,h,ref.width,ref.height,scale);
        result.boxes[i]=CCPCompactBFrame(grid,i,base,w,h);
    }
    return result;
}
static inline bool CCPCompatibleSurface(double w,double h,double otherW,double otherH,double scale) {
    if (!(w>0 && h>0 && otherW>0 && otherH>0) || !isfinite(w+h+otherW+otherH)) return false;
    double tolerance=1./fmax(1,scale)+.001;
    return fabs(w-otherW)<=tolerance && fabs(h-otherH)<=tolerance;
}
static inline CCRect CCPIconBox(double w,double h,bool wide,double scale) {
    if (!isfinite(w) || !isfinite(h) || w<=0 || h<=0) return (CCRect){0};
    if (!wide) {
        double d=fmin(68,fmin(w,h)*.696);
        return (CCRect){(w-d)/2,(h-d)/2,d,d};
    }
    if (!isfinite(scale) || scale<=0) scale=1;
    // B uses a 56 pt disc inside a 79 pt row. Snap the diameter before
    // the origin so both axes have an identical physical pixel count.
    double edge=fmin(h,w/2.16);
    double d=CCPPointToPixel(fmin(68,edge*(56./79.)),scale);
    return (CCRect){CCPPointToPixel((edge-d)/2,scale),
                    CCPPointToPixel((h-d)/2,scale),d,d};
}
typedef struct { double cx,cy,scale; } CCPIconPlacement;
// The visible round control is not necessarily centered in its controller.
// Offset the *controller center* by the scaled difference, not by its frame.
// Fit a measured round button in either direction for wide tiles only.
// The fallback wrapper, non-circular views and 1x1 controls never upscale.
static inline CCPIconPlacement CCPFitIcon(CCRect slot,CCRect disc,double midX,double midY,
                                        bool measuredWide) {
    double x=slot.x+slot.width/2,y=slot.y+slot.height/2;
    double size=fmax(disc.width,disc.height);
    if (!(disc.width>0 && disc.height>0 && slot.width>0 && slot.height>0) ||
        !isfinite(size) || !isfinite(disc.x+disc.y+midX+midY)) return (CCPIconPlacement){x,y,1};
    bool canGrow=measuredWide && size>=36 && fabs(disc.width-disc.height)<=1;
    double scale=fmin(canGrow?4./3.:1,fmin(slot.width,slot.height)/size);
    return (CCPIconPlacement){x+(midX-disc.x-disc.width/2)*scale,
                             y+(midY-disc.y-disc.height/2)*scale,scale};
}
// A long subtitle sits lower than the center line. Leave room for the
// trailing arc at maximum rounding without wasting text space at radius 0.
static inline double CCPTextInset(double height,double radius,double y) {
    double r=fmin(fmax(0,radius),height/2);
    double dy=fmax(0,fmin(height/2,y)-(height/2-r));
    return fmax(5,r-sqrt(fmax(0,r*r-dy*dy))+2);
}

typedef struct { CCRect name,status,dot; } CCPTextLayout;
static inline CCPTextLayout CCPWideText(double w,double h,CCRect disc,double radius,
                                       bool active,double scale) {
    if (!(w>0 && h>0 && disc.width>0) || !isfinite(w+h+disc.x+disc.width)) return (CCPTextLayout){0};
    if (!isfinite(scale) || scale<=0) scale=1;
    double offset=fmax(9.5,fmin(10,h*.136)),mid=h/2;
    // B keeps about 6.7 points of breathing room after the larger disc.
    double edge=disc.x+disc.width;
    double left=CCPPointToPixel(fmin(fmin(h,w/2.16)-1,edge+6.75),scale);
    left=fmax(left,ceil((edge+fmin(5,w*.04))*scale-1e-7)/scale);
    double right=floor((w-CCPTextInset(h,radius,offset+9))*scale+1e-7)/scale;
    double width=fmax(0,right-left),dx=active?fmin(10,width):0;
    double diameter=CCPPointToPixel(5.5,scale);
    double dotY=CCPPointToPixel(mid+offset-diameter/2,scale);
    return (CCPTextLayout){
        .name={left,mid-offset-10,width,20},
        .status={left+dx,mid+offset-8,width-dx,16},
        .dot={left,dotY,diameter,diameter}
    };
}
