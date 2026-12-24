#pragma once
#include "MusicCorner98.h"
typedef struct { double x,width,top,height; } CCBand106;
static inline CCPMusicValues CCNeutral106(CCPMusicValues v) {
    v.seekX=v.timeY=0; v.length=1;
    return v;
}
// Reserve a strip under the text when a disc or its badge would reduce
// the entire artwork to a hairline. Keep the original header geometry.
static inline CCBand106 CCBandFit106(CCPMusicFrames f,CCPMSpectrumSpace space,
        CCPMCornerRect corner,CCPMExclusion ex,double w,double h,bool sheet,double margin) {
    double base=space.top+space.height;
    double top=f.labelY+ceil(1.22*f.font)+3;
    double belowGIF=corner.side>0?corner.y+corner.side+2:0;
    double left=10,right=w-10;
    double radius=fmax(ex.r,f.side*.5*(1+fmax(0,margin)));
    double badge=sheet?.41*fmax(16,22*f.side/76.):0;
    double coverEnd=f.coverX+fmax(radius,f.side*.5+badge)+3;
    double bottom=f.coverY+fmax(radius,f.side*.5+badge)+2;
    if(sheet) right-=12;
    if(!sheet && CCPMusicPortrait(w,h)) top=fmax(top,bottom);
    double full=base-fmax(top,bottom);
    if(full<22 && base-top>full+3 && right-coverEnd>=60)
        left=fmax(left,coverEnd);
    else top=fmax(top,bottom);
    // A large corner GIF must not collapse the entire strip either.
    if (belowGIF>top && base-belowGIF<22 && corner.x-left>92 && base-top>=28)
        right=fmin(right,corner.x-3);
    else top=fmax(top,belowGIF);
    double height=CCPMLimit(base-top,2,sheet?46:40);
    return (CCBand106){(left+right)*.5,right-left,base-height,height};
}
// Move the interactive rail without moving the spectrum or the header.
static inline CCPMusicFrames CCRail106(CCPMusicFrames f,CCPMusicValues v,
        double w,double knob,double base) {
    double pad=f.stackedTime?fmax(12,knob*.5+8):52+fmax(0,knob*.5-1);
    double limit=fmax(f.length,w-2*pad);
    f.length=CCPMLimit(f.length*v.length,18,limit);
    double room=fmax(0,(limit-f.length)*.5);
    f.seekX=w*.5+CCPMLimit(v.seekX,-room,room);
    double lower=fmin(f.seekY,base+fmax(6,knob*.5+1));
    double upper=f.buttonY-f.buttonSide*.5-fmax(12,knob*.5+2);
    if(f.stackedTime) upper=fmin(upper,f.timeY-7-fmax(4,knob*.5+1));
    f.seekY=CCPMLimit(f.seekY+v.timeY,lower,fmax(f.seekY,upper));
    return f;
}

// Use spare header padding only when the user has not offset the caption.
static inline void CCHeadroom106(CCPMusicFrames *f,CCPMSpectrumSpace space,double w,double h) {
    double line=ceil(1.22*f->font)+1.5;
    double minY=CCPMusicPortrait(w,h)?f->coverY+f->side*.5+5+line:line+3;
    double target=space.top+space.height-36-line-1.5;
    f->labelY=fmin(f->labelY,fmax(minY,target));
}
