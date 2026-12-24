#pragma once
#include "MusicExpanded.h"
#include "../MusicPlus/CCPMSeek.h"

// Response and gesture curves from the supplied R6 visualizer.
static inline double FMBarHeight(double current, double target, unsigned index, unsigned count) {
    float middle = (float)(count / 2 ? count / 2 : 1);
    double distance = fabsf((float)index - middle) / middle;
    double delta = fma(CCPMUnit(target), 30., 2.) - current;
    double factor = delta > 0 ? fma(distance, .20, .38) : fma(distance, .10, .08);
    return fmax(2., fmin(32., fma(delta, factor, current)));
}

typedef struct { double x, y; } FMDragScale;
static inline FMDragScale FMStretch(float touch, float previous) {
    double amount = fmin(1., 22. * fabsf(touch - previous));
    return (FMDragScale){fma(amount, .012, 1.), fma(amount, .1, 1.)};
}

typedef struct {
    double x, y, vx, vy, size, life, maxLife, swayPhase, swaySpeed;
} FMMeteor;

// Padding includes the spawn jitter, maximum displacement and halo.
enum { FMMeteorInsetX = 40, FMMeteorInsetY = 12, FMMeteorHeight = 80 };

static inline void FMAdvanceMeteor(FMMeteor *p, double dt, double friction) {
    p->vx *= friction;
    p->vy = p->vy * friction + .04 * dt;
    p->x += (p->vx + .15 * sin(p->swayPhase)) * dt;
    p->y += p->vy * dt;
    p->swayPhase += p->swaySpeed * dt;
    p->life += dt;
}

static inline unsigned CCPMSpectrumCount(double width) {
    return !isfinite(width) || width<3 ? 0 : (unsigned)CCPMLimit(floor(width/6),1,96);
}
static inline double CCPMKnobSize(double x) {
    return isfinite(x) ? round(2*CCPMLimit(x,5,25))*.5 : 12;
}
static inline double CCPMBarGap(double knob) { return fmax(10,knob*.5+3.5); }

// Preserve the position and width configured on the Layout page. The knob
// extends past either end, so reserve space for the time labels separately.
typedef struct { double height,top,leftWidth,rightWidth; } CCPMSpectrumSpace;
static inline CCPMSpectrumSpace CCPMSpectrumFit(CCPMusicFrames *a, double w, double h,
                                               bool expanded, bool enabled, double knob) {
    CCPMSpectrumSpace out={0,a->seekY-6,39,41};
    if (!a->side) return out;
    if (!enabled && knob==0) return out;
    bool portrait=!expanded && CCPMusicPortrait(w,h);
    double r=knob>0?knob*.5+3:0;
    double gap=enabled?CCPMBarGap(knob):fmax(6,r);
    double bottomButtons=a->buttonY-a->buttonSide*.5;
    if (knob>0 && a->stackedTime) {
        double inset=r+(expanded?7:5);
        a->length=fmin(a->length,w-2*inset);
        a->seekX=CCPMLimit(a->seekX,inset+a->length/2,w-inset-a->length/2);
        a->timeY=fmin(bottomButtons-7,fmax(a->timeY,a->seekY+r+7));
        a->seekY=fmin(a->seekY,a->timeY-r-7);
    } else if (knob>0) {
        out.leftWidth=fmin(39,a->seekX-a->length*.5-r-9);
        out.rightWidth=fmin(41,w-a->seekX-a->length*.5-r-9);
        a->timeY=a->seekY=fmin(a->seekY,bottomButtons-r);
    }
    if (!expanded) {
        // Even at extreme offsets retain two 9 pt lines, their gap, and
        // the vertical gap below the knob on cells with stacked labels.
        double minSeek=gap+25+(portrait?13:0)+(enabled?2:0);
        if (a->seekY<minSeek) {
            a->seekY=minSeek;
            double lower=a->stackedTime?fmax(r+7,12):0;
            a->timeY=fmax(a->timeY,a->seekY+lower);
            double topButtons=fmax(a->timeY+7,a->seekY+fmax(r,12));
            a->buttonY=fmax(a->buttonY,topButtons+a->buttonSide*.5);
        }
    }
    double bottom=a->seekY-gap, line=ceil(a->font*1.22)+1.5;
    double top=2;
    double textReserve=expanded?18:0;
    double minImage=fmin(a->side,portrait?30:22);
    double content=portrait?minImage+3+line*2:fmax(minImage,textReserve+line*2);
    if (expanded) content=fmax(content,44);
    // Reserve full R6 height if it fits. Header features have priority on
    // short panels. Keep normal offsets when the spectrum switch is off.
    double band=enabled?CCPMLimit(bottom-top-content-2,2,32):0;
    double ceiling=bottom-band-2;
    double badge=expanded?fmax(16,22*a->side/76.)*.41:0;
    if (!enabled && a->coverY+a->side*.5+badge<=ceiling && a->labelY+line<=ceiling &&
        (!expanded || a->coverY+22<=ceiling)) {
        out.top=bottom;
        return out;
    }
    double minimum=portrait?10:0;
    double maxLine=(ceiling-top-textReserve-(portrait?minimum+3:0))*.5;
    if (line>maxLine) {
        a->font=CCPMLimit((floor(maxLine-1.5)-.001)/1.22,7,a->font);
        line=ceil(a->font*1.22)+1.5;
    }
    double maxSide=ceiling-top-badge-(portrait?2*line+3:0);
    if (enabled && !expanded && !portrait && w>=215) maxSide=fmin(maxSide,a->side*.9375);
    a->side=fmax(10,fmin(a->side,maxSide));
    double limit=ceiling-badge-(portrait?2*line+3:0)-a->side*.5;
    double desired=a->labelY;
    if (enabled && !expanded && !portrait && w>=215) {
        double center=36+(a->seekY-104)*.5;
        limit=fmin(limit,center);
        desired=fmin(desired,center);
    }
    a->coverY=CCPMLimit(a->coverY,top+a->side*.5,limit);
    double textTop=portrait?a->coverY+a->side*.5+3:top;
    a->labelY=CCPMLimit(desired,textTop+line,ceiling-line);
    out.height=band;
    out.top=bottom-band;
    return out;
}

// The output controls have their own geometry in expanded mode. Their
// original coordinates remain unchanged unless the new track needs room.
static inline void CCPMSpectrumSheet(CCPMExpanded *sheet,CCPMusicFrames f,CCPMSpectrumSpace space) {
    sheet->music=f;
    sheet->deviceH=ceil(1.27*fmax(10,f.font*.71));
    sheet->deviceY=fmin(sheet->deviceY,f.labelY-ceil(1.22*f.font)-2.5-sheet->deviceH*.5);
    sheet->routeY=fmax(22,fmin(sheet->routeY,space.top-23));
    sheet->seekHit=fmin(sheet->seekHit,2*(f.seekY-f.coverY-f.side*.5));
}

// Wide compact tiles can share the space beneath a circular album with the
// left end of the spectrum. All values in panel points, computed at layout.
typedef struct { double x,y,r,base; } CCPMExclusion;
static inline CCPMExclusion CCPMFitRing(CCPMusicFrames *f,CCPMusicFrames before,
            double width,double height,bool expanded,bool enabled,double knob,
            CCPMSpectrumSpace *s) {
    if (!enabled || expanded || width<140 || CCPMusicPortrait(width,height) ||
        !before.side || s->height<2) return (CCPMExclusion){0};
    double base=f->seekY-CCPMBarGap(knob);
    double half=(base-8.)*.5;
    double edge=fmin(fmin(f->coverX,width-f->coverX),f->labelX-f->coverX)-3.;
    double r=fmin(edge,fmin(half,before.side*.76));
    if (r<16 || 2*r<f->side || r<=s->top-f->coverY-2) return (CCPMExclusion){0};
    double y=CCPMLimit(before.coverY,2+r,base-6-r);
    f->side=fmin(before.side,2*r);
    f->coverY=y;
    double line=ceil(f->font*1.22)+1.5;
    // Move the text back towards the album center when its two lines fit.
    f->labelY=CCPMLimit(before.labelY,line+2.,base-4.-line);
    s->height=CCPMLimit(base-f->labelY-line-2.,2.,32.);
    s->top=base-s->height;
    return (CCPMExclusion){f->coverX,y,r,base};
}
static inline double CCPMBarLimit(CCPMExclusion ex,double center,double height) {
    if (!(ex.r>0 && height>=2)) return 32;
    double dx=fmax(0.,fabs(ex.x-center)-1.5),r=ex.r+2;
    if (dx>=r) return 32;
    double free=ex.base-ex.y-sqrt(r*r-dx*dx);
    return CCPMLimit(free*32./height,2.,32.);
}
