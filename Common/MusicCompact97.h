#pragma once
#include "CCPMAlbumLayout76.h"
#include "CornerGIF.h"

// Use the module's original artwork slot, before spectrum fitting. Reserve
// space for a knob, captions and GIF without changing the artwork scale.
static inline CCPMCornerRect CCPMCompact103(CCPMusicFrames *f, CCPMusicFrames original,
        CCPMusicValues v,double w,double h,double requested,bool spectrum,double knob,
        CCPMSpectrumSpace *space) {
    if (!original.side || !isfinite(w+h+requested) || w<104 || h<104) return (CCPMCornerRect){0};
    bool tall=CCPMusicPortrait(w,h),small=w<215;
    double inset=small?7:9;
    double base=f->seekY-CCPMBarGap(knob);
    // On narrow tiles use surplus thumb padding before changing the slot.
    // Leave room for the extra half point of radius during a drag.
    base=fmax(base,fmin(f->seekY-knob*.5-.5,original.side+2));
    double line=ceil(f->font*1.22)+1.5;
    // On a short portrait panel reduce caption padding before taking any
    // room from the artwork. Preserve a minimum two-point spectrum.
    double clearance=base-2-original.side;
    if (tall && clearance<2*line+7) {
        f->font=CCPMLimit((floor((clearance-7)*.5-1.5)-.001)/1.22,7,f->font);
        line=ceil(f->font*1.22)+1.5;
    }
    double reserved=tall?2*line+5:0;
    // Under combined maximum offsets a provisional height can be short
    // by a fraction of a point. Spend a point of spectrum before resizing.
    double minBand=CCPMLimit(base-original.side-reserved,1,2);
    double side=fmin(original.side,fmax(10,base-minBand-reserved)),half=side*.5;
    double block=fmax(side+reserved,2*line);
    double free=base-block;
    double top=CCPMLimit((free-minBand)*.35,0,4);
    double bottom=base-CCPMLimit((free-top)*.48,minBand,9);
    double gap=small?6:10;
    double minText=fmin(small?fmin(44,w*.27):60,w-2*inset-gap-side);
    double available=w-2*inset-side-(tall?0:gap+minText);
    double edge=fmax(0,fmin(requested,fmin(w*(small?.27:.26),available-4)));
    edge=fmin(edge,fmax(0,fmin(base-minBand,bottom-reserved)-inset));
    double right=w-inset-(edge>0?edge+4:0);
    double limit=right-(tall?0:gap+minText);
    double centerY=(top+bottom-reserved)*.5;
    double x=tall?w*.5:fmax((small?9:14)+half,fmin(centerY,limit*.5+2));
    f->side=side;
    f->coverX=CCPMLimit(x+v.artX,inset+half,limit-half);
    f->coverY=CCPMLimit(centerY+v.artY,top+half,bottom-half-reserved);
    if (tall) {
        double shift=CCPMLimit(v.textX,-(w-64)/2,(w-64)/2);
        f->labelWidth=w-16-2*fabs(shift);
        f->labelX=(w-f->labelWidth)*.5+shift;
        double low=fmax(f->coverY+half+5,inset+edge+2);
        f->labelY=CCPMLimit((low+bottom)*.5+v.textY,low+line,bottom-line);
    } else {
        double after=f->coverX+half+gap;
        double desired=fmax(after,small?64:98)+v.textX;
        f->labelX=CCPMLimit(desired,after,right-minText);
        f->labelWidth=right-f->labelX;
        f->labelY=CCPMLimit(centerY+v.textY,top+line,bottom-line);
    }
    double occupied=fmax(f->coverY+half,f->labelY+line);
    if (edge>0) occupied=fmax(occupied,inset+edge);
    space->height=spectrum?CCPMLimit(base-occupied-2,minBand,32):0;
    space->top=base-space->height;
    return (CCPMCornerRect){w-inset-edge,inset,edge};
}

// Fit the requested sheet size before any effects. Reserve the maximum
// thumb radius, spectrum floor and badge overhang, even when disabled.
// Slide large covers left just enough to keep the label column unchanged.
static inline void CCPMScaleSheet104(CCPMusicFrames *f,double scale) {
    if (f->side<=0 || !isfinite(scale) || scale<=0 || scale==1) return;
    const double original=f->side;
    double width=(f->labelX-6)/(1+.41*22/76.);
    // At maximum thumb size the time labels may push the seek bar up.
    double seek=fmin(f->seekY,f->buttonY-f->buttonSide*.5-7-(25*.5+3+7));
    double height=seek-CCPMBarGap(25)-3;
    double limit=fmax(original,fmin(width,height));
    f->side=fmin(original*CCPMLimit(scale,.5,1.25),limit);
    if (f->side>original) {
        double badge=.41*fmax(16,22*f->side/76.);
        f->coverX=fmax(3+f->side*.5,fmin(f->coverX,f->labelX-3-badge-f->side*.5));
    }
}

// Keep the sheet badge and square corners out of the columns below the
// cover. The expanded layout has its own size, independent of compact zoom.
static inline void CCPMSheetAlbum103(CCPMusicFrames *f,CCPMusicFrames original,
        bool spectrum,double knob,CCPMSpectrumSpace *space) {
    f->side=original.side;
    double base=f->seekY-CCPMBarGap(knob);
    // The host may briefly present a 225 pt sheet during rotation.
    base=fmax(base,fmin(f->seekY-knob*.5-.5,f->side+3));
    double half=f->side*.5,badge=fmax(16,22*f->side/76.)*.41;
    f->coverY=CCPMLimit(original.coverY,half+1,base-half-badge-4);
    double bottom=fmax(f->coverY+half+badge,f->labelY+ceil(f->font*1.22)+1.5);
    space->height=spectrum?CCPMLimit(base-bottom-2,2,32):0;
    space->top=base-space->height;
}

// Share the space below a round cover with the spectrum. Only the columns
// under the disc and the source badge need a lower ceiling.
static inline CCPMExclusion CCPMEffectSpace103(CCPMusicFrames f, double w, double h,
        bool expanded,bool roundCover,double margin,bool spectrum,CCPMCornerRect gif,CCPMSpectrumSpace *space) {
    if (!spectrum || !f.side || space->height<2 || (!expanded && CCPMusicPortrait(w,h)))
        return (CCPMExclusion){0};
    double base=space->top+space->height;
    if (!roundCover) {
        if (margin>0) {
            double occupied=f.coverY+f.side*.5*(1+margin)+2;
            space->height=fmin(space->height,fmax(2,base-occupied));
            space->top=base-space->height;
        }
        return (CCPMExclusion){0};
    }
    double room=fmin(fmin(f.coverX,f.labelX-f.coverX),fmin(f.coverY,base-f.coverY-2))-2;
    if (room<f.side*.5) return (CCPMExclusion){0};
    double edge=f.labelY+ceil(1.22*f.font)+1.5;
    if (gif.side>0) edge=fmax(edge,gif.y+gif.side);
    space->height=CCPMLimit(base-edge-2,2,32);
    space->top=base-space->height;
    return (CCPMExclusion){f.coverX,f.coverY,room,base};
}

// On very short sheets tuck only the source badge into the cover. A
// circular exclusion already shortens the columns under the badge.
static inline double CCPMBadgeTop103(CCPMusicFrames f,double edge,CCPMSpectrumSpace space,CCPMExclusion ex) {
    double bottom=ex.r?ex.base-2:space.top;
    return fmin(f.coverY+f.side*.5-.59*edge,bottom-edge);
}
