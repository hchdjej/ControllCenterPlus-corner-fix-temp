#pragma once
#include "SliderLayout.h"
#include <stdint.h>

#ifdef __OBJC__
#define CCPSquareEnabled @"ccbSliderSquareEnabled"
#endif

// The grid owns the compact footprint. A grouped control still occupies its
// native row. A size of zero or SIZE_MAX denotes an unavailable module.
static inline CCSize CCPSquareGrid(CCSize size,bool square) {
    if (!square || !size.width || !size.height || size.width==SIZE_MAX || size.height==SIZE_MAX)
        return size;
    return (CCSize){1,1};
}
static inline bool CCPSquareFits(double w,double h) {
    return isfinite(w) && isfinite(h) && w>=32 && h>=32 && w<=168 && h<=168 &&
        fabs(w-h)<=fmax(3.,fmin(w,h)*.085);
}
static inline bool CCPSquareVisible(bool on,bool expanded,bool grouped,bool split,double w,double h) {
    return on && !expanded && !grouped && !split && CCPSquareFits(w,h);
}
static inline bool CCPSquareHorizontal(bool square,bool landscape,bool grouped,bool expanded,bool openWide) {
    if (expanded) return (square || landscape) && openWide;
    return grouped || (!square && landscape);
}


// The system owns the track, fill and touch handling. Only reserve space for
// the optional labels. The glyph stays fixed as the level and font change.
static inline CCSliderLayout CCPSquareContents(double w,double h,bool percent,bool caption,
                                              double requested,double offset) {
    CCSliderLayout l={0};
    if (!CCPSquareFits(w,h)) return l;
    const bool pair=percent && caption, text=percent || caption;
    const double e=fmin(w,h),x=w*.5,y=h*.5;
    const double icon=fmin(36,e*(text?.42:.46)),gy=y+e*(pair?.19:text?.128:0);
    l.glyph=(CCRect){x-icon*.5,gy-icon*.5,icon,icon};
    if (!text) return l;
    const double top=y-e*.38,bottom=gy-icon*.5-e*.035;
    const double gap=pair?e*.012:0,units=(percent?1.24:0)+(caption?1.1:0);
    const double font=isfinite(requested) && requested>0?requested:13;
    l.fontSize=fmin(fmin((bottom-top-gap)/units,e*(pair?.16:.205)),fmax(4,font));
    const double numH=percent?l.fontSize*1.24:0,capH=caption?l.fontSize*1.1:0;
    const double height=numH+capH+gap;
    const double shift=percent && isfinite(offset)?offset:0;
    const double first=CCSliderClamp((top+bottom-height)*.5+shift,top,bottom-height);
    // Even fully rounded cells have room for the text at this chord.
    const double radius=e*.48;
    if (percent) {
        double dy=y-first;
        double half=fmin(e*.36,sqrt(fmax(0,radius*radius-dy*dy)));
        l.number=(CCRect){x-half,first,2*half,numH};
    }
    if (caption) {
        double pos=first+numH+gap,dy=y-pos;
        double half=fmin(e*.405,sqrt(fmax(0,radius*radius-dy*dy)));
        l.caption=(CCRect){x-half,pos,2*half,capH};
    }
    return l;
}
