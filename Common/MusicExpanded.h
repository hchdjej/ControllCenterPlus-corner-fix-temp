#pragma once
#include "MusicGeometry.h"

// Expanded now playing has one layout, independent of compact presets.
// Units are points. On a 390 pt display the target panel is 350 by 345.
typedef struct {
    double w,h;
} CCPMPanelSize;
static inline CCPMPanelSize CCPMPreferred(double w,double h) {
    if (!isfinite(w) || w<=0) w=390;
    if (!isfinite(h) || h<=0) h=844;
    return (CCPMPanelSize){CCPMLimit(w-40,240,350),CCPMLimit(h-48,244,345)};
}
typedef struct {
    CCPMusicFrames music;
    double height,routeX,routeY,deviceY,deviceH,volumeY,volumeInset;
    double footerY,footerW,footerH,seekHit;
} CCPMExpanded;
static inline CCPMExpanded CCPMExpandFit(double w,double h) {
    CCPMExpanded out={0};
    if (!isfinite(w) || !isfinite(h) || w<218 || h<225) return out;
    const double scale=CCPMLimit(fmin(w/350.,h/345.),.66,1);
    out.footerH=CCPMLimit(48*scale,44,48);
    out.footerW=fmin(266,w-12);
    out.footerY=h-out.footerH*.5;
    out.height=h-out.footerH-15*scale;
    const double body=out.height;
    const double pad=22*scale;
    CCPMusicFrames *a=&out.music;
    a->coverX=59*scale;a->coverY=body*(58./282);
    a->side=fmin(76*scale,2*(a->coverY-7));
    out.routeX=w-fmax(31,43*scale);out.routeY=a->coverY;
    a->labelX=113*scale;
    a->labelWidth=out.routeX-26-a->labelX;
    a->font=CCPMLimit(fmin(18.5*scale,body/14.),11,18.5);
    a->labelY=body*(68./282);
    out.deviceH=ceil(1.27*fmax(10,a->font*.71));
    double labelTop=a->labelY-ceil(a->font*1.22)-1.5;
    out.deviceY=fmin(body*(32./282),labelTop-1-out.deviceH*.5);
    a->seekX=w*.5;
    a->seekY=body*(124./282);
    a->length=w-2*pad;
    a->timeY=a->seekY+fmax(13,19*scale);
    a->stackedTime=1;
    a->buttonSide=CCPMLimit(body*.20,36,56);
    a->step=fmin(w*.262,96);
    out.volumeY=body-CCPMLimit((body-170)*.125+21,21,35);
    out.volumeInset=fmax(36,50*scale);
    a->buttonY=CCPMLimit(body*(190./282),a->timeY+7+a->buttonSide/2,
                        out.volumeY-18-a->buttonSide/2);
    out.seekHit=fmin(36,fmin(2*(a->seekY-a->coverY-a->side*.5-2),
                                  2*(a->buttonY-a->buttonSide*.5-a->seekY-1)));
    return out;
}

// A matched completion or a fresh presentation invalidates overdue work.
// Ignore a completion for the opposite direction during a reversal.
typedef struct { uint64_t ticket; bool target,moving; } CCPMExpansion;
static inline uint64_t CCPMExpandBegin(CCPMExpansion *s,bool target) {
    s->moving=true;s->target=target;return ++s->ticket;
}
static inline bool CCPMExpandComplete(CCPMExpansion *s,bool expanded,uint64_t ticket) {
    if (ticket!=s->ticket || !s->moving || s->target!=expanded) return false;
    s->moving=false; return true;
}
static inline void CCPMExpandReset(CCPMExpansion *s) {
    ++s->ticket;s->target=false;s->moving=false;
}

// The controller and the regression test both use the same decision.
// A host may supply a compact intermediate frame while its sheet animates.
static inline CCPMusicFrames CCPMVisibleFrames(const CCPMExpansion *state,double w,double h,
                                             CCPMusicValues compact,CCPMExpanded *sheet) {
    *sheet=state->target?CCPMExpandFit(w,h):(CCPMExpanded){0};
    return sheet->music.side>0?sheet->music:CCPMusicFit(w,h,compact);
}
