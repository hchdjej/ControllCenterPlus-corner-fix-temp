#pragma once
#include <math.h>
#include <stdbool.h>
#include "Geometry.h"

typedef struct {
    CCRect number, caption, glyph;
    double fontSize;
} CCSliderLayout;

static inline double CCSliderClamp(double v,double lo,double hi) {
    return fmax(lo,fmin(v,hi));
}
static inline int CCSliderPercent(double value) {
    return (int)lround(CCSliderClamp(value,0,1)*100);
}

static inline int CCLevelAxis(bool active,bool horizontal,bool expanded,bool openWide,int stock) {
    if (!active) return stock;
    return horizontal ? CCSliderAxis(1,expanded,openWide,stock) : 0;
}
static inline bool CCLevelShowsReadout(bool active,bool expanded,bool split,double w,double h) {
    return active && !expanded && !split && w>=20 && h>=20;
}

// One drag starts at the existing system level. Discard overshoot at
// the ends so that reversing a swipe changes the value immediately.
typedef struct { double anchor,origin,width; } CCWideDrag;
static inline bool CCWideShouldBegin(double dx,double dy) {
    return isfinite(dx) && isfinite(dy) && fabs(dx)>fabs(dy);
}
static inline CCWideDrag CCWideStart(double value,double width) {
    return (CCWideDrag){CCSliderClamp(value,0,1),0,width};
}
static inline double CCWidePosition(CCWideDrag *drag,double translationX) {
    if (!isfinite(translationX) || !(drag->width>0)) return drag->anchor;
    double value=drag->anchor+(translationX-drag->origin)/drag->width;
    if (value<=0 || value>=1) {
        drag->anchor=CCSliderClamp(value,0,1);
        drag->origin=translationX;
        return drag->anchor;
    }
    return value;
}
static inline bool CCUseWideSlider(bool enabled,bool wide,bool expanded,bool expandWide,
                                    bool split,double width,double height) {
    return enabled && !split && width>height && height>=20 &&
        CCLevelAxis(true,wide,expanded,expandWide,0);
}

// The compact tile is 2x1 or 1x2 including the intervening grid gap.
// Keep the symbol and the centre of each line stable while the digits grow.
static inline CCSliderLayout CCSliderContents(double w,double h,bool horizontal,
    bool percent,bool caption,double requestedFont,double shift) {
    CCSliderLayout out={0};
    if (!(w>=20 && h>=20)) return out;
    const double edge=fmin(w,h), icon=fmin(36,edge*.46);
    // The compact 2x1 reference has its glyph at x = 100/345, while
    // the numeric column stays at 218/345, regardless of the level.
    const double gx=horizontal?w*(100./345.):w*.5;
    const double gy=horizontal?h*.5:h-edge*.5;
    out.glyph=(CCRect){CCSliderClamp(gx-icon*.5,2,w-icon-2),
                       CCSliderClamp(gy-icon*.5,2,h-icon-2),icon,icon};
    if (!percent && !caption) return out;
    double left=3,right=w-3,top=2,bottom=h-2;
    if (horizontal) {
        if (out.glyph.x+icon*.5<=w*.5) left=out.glyph.x+icon+3;
        else right=out.glyph.x-3;
    } else bottom=out.glyph.y-3;
    const double width=right-left, height=bottom-top;
    if (width<5 || height<6) return out;
    const bool pair=percent && caption;
    double size=fmin(CCSliderClamp(requestedFont,3,96),height/(pair?2.52:1.26));
    if (percent) size=fmin(size,width/3.35);
    out.fontSize=size;
    const double lineH=size*1.26;
    const double rowGap=pair?fmin(height-lineH,fmax(lineH,edge*.26)):0;
    const double halfH=(lineH+rowGap)*.5;
    if (!percent) shift=0;
    double x=w*.5,y=h*.49;
    if (horizontal) {
        const double halfMin=fmin(width,fmax(size*3.4,fmin(42,width)))*.5;
        x=CCSliderClamp(w*(218./345.)+shift,left+halfMin,right-halfMin);
        y=h*.484;
    } else y+=shift;
    y=CCSliderClamp(y,top+halfH,bottom-halfH);
    const double halfW=fmin(caption?width:size*1.8,fmin(x-left,right-x));
    if (percent) out.number=(CCRect){x-halfW,y-halfH,2*halfW,lineH};
    if (caption) out.caption=(CCRect){x-halfW,y-halfH+rowGap,2*halfW,lineH};
    return out;
}

// Scale the large horizontal track from the short screen side, even in landscape.
static inline double CCWideTrackWidth(double shortSide) {
    return CCSliderClamp(shortSide*.685,180,300);
}
static inline double CCWideTrackHeight(double shortSide) {
    return CCSliderClamp(shortSide*.273,84,120);
}
