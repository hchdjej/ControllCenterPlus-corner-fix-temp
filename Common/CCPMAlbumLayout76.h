#pragma once
#include "CCPMSpectrum.h"
#include "../MusicPlus/AlbumMath.h"

// Enlarge the requested artwork, while preserving the user's size setting,
// offsets, title width, route, transport row, timestamps and scrub targets.
static inline CCPMExclusion CCPMAlbumLayout76(CCPMusicFrames *a,CCPMusicFrames original,
    double w,double h,bool expanded,bool spectrum,bool ring,double knob,
    CCPMSpectrumSpace space,CCPMExclusion existing) {
    if (!a->side || !original.side || w<104 || h<104) return existing;
    bool vertical=!expanded && CCPMusicPortrait(w,h);
    const double x=a->coverX,old=a->side;
    double goal=fmax(old,1.18*original.side);
    double right=vertical?w:a->labelX;
    double edge=fmin(x,right-x)-2.5;
    if (edge<=0) return existing;
    double base=a->seekY-CCPMBarGap(knob);
    double caption=vertical?a->labelY-ceil(a->font*1.22)-3:h;
    if (ring && spectrum && !vertical && space.height>=2 && w>=140) {
        // Leave the outer caps at least 2 pt above a minimum-height bar.
        // reserveRing: clips only columns which meet the actual circular area.
        double r=fmin(edge,fmin((base-5.75)*.5,goal*.81));
        if (r>=fmax(16.,fmax(old*.5,existing.r))) {
            double y=CCPMLimit(original.coverY,1.5+r,base-4.25-r);
            double side=fmin(goal,r*2);
            if (expanded) {
                // Keep the source badge clear of the labels and the spectrum.
                double free=fmin(edge,base-y-4.25);
                side=fmin(side,fmin(2*(free-6.56),free/(.5+22*.41/76)));
            }
            if (side>=old && (!expanded || y+side*.5+10<=a->seekY)) {
                a->coverY=y;a->side=side;
                return (CCPMExclusion){x,y,r,base};
            }
        }
    }
    if (existing.r>0) return existing;
    double lower=fmin(caption,spectrum?space.top-1:a->seekY-fmax(7,knob*.5+3.5));
    double free=fmin(edge,fmin(a->coverY-1.5,lower-a->coverY));
    if (expanded) goal=fmin(goal,fmin(2*(free-6.56),free/(.5+22*.41/76)));
    a->side=fmax(old,fmin(goal,free*2));
    return existing;
}

// Give a decorated cover the same spectrum clearance as a rhythm ring,
// including when the user has switched off both progress and rhythm rings.
static inline CCPMExclusion CCPMFrameAlbum95(CCPMusicFrames *f,CCPMusicFrames header,
        double w,double h,bool expanded,bool spectrum,bool ring,bool bars,double knob,
        CCPMSpectrumSpace *space) {
    bool reserve=ring || bars;
    CCPMExclusion ex=CCPMFitRing(f,header,w,h,expanded,spectrum && reserve,knob,space);
    ex=CCPMAlbumLayout76(f,header,w,h,expanded,spectrum,reserve,knob,*space,ex);
    // Use the actual album size requested by the layout instead of scaling
    // the cover to a fraction of a large virtual artboard.
    if (bars && !ring) f->side=fmin(f->side,header.side);
    return ex;
}

// Fit the disc and all 72 tips as one unit. On tight tiles compress only
// the radial distance to the tips, keeping at least 78% of each stroke.
// The audio value and the amplitude range of the analyzer are unchanged.
static inline double CCPMRingDisc76(double goal,double room,bool progress,double width,
                                      double strength,double zoom,double *reach) {
    double start=FMAlbumGeometry(progress,width).start;
    double length=FMSpokeEnd(start,1.,strength)-start;
    double budget=fmax(1.,room)*64./zoom;
    double diameter=fmin(goal,budget/(start+2.2+.78*length));
    *reach=CCPMLimit((budget/diameter-start-2.2)/length,.78,1.);
    return diameter;
}
static inline double CCPMTip76(double start,double level,double strength,double reach) {
    return start+(FMSpokeEnd(start,level,strength)-start)*(reach>0?reach:1.);
}

// An expanded application's square badge protrudes below the lower-right
// arc. Reserve that rectangle as well as the circular spectrum exclusion.
static inline double CCPMAlbumColumn76(CCPMExclusion ex,double x,double height,double badgeSide) {
    double limit=CCPMBarLimit(ex,x,height);
    if (ex.r<=0 || height<2 || badgeSide<=0)return limit;
    double edge=fmax(16.,22*badgeSide/76.);
    double center=ex.x+badgeSide*.5;
    if (x+1.5<center-.59*edge-1 || x-1.5>center+.41*edge+1)return limit;
    double gap=ex.base-ex.y-badgeSide*.5-.41*edge-1.5;
    return fmin(limit,CCPMLimit(gap*32./height,2.,32.));
}
