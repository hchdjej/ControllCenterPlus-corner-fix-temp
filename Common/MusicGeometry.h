#pragma once
#include "Geometry.h"
#include <math.h>
#include <stdbool.h>
#include <stdint.h>

// The index order is persistent and follows MusicLayout in Settings.json.
static inline CCSize CCPMusicGrid(bool enabled, int mode) {
    static const CCSize sizes[]={{2,3},{4,2},{3,2},{2,2}};
    return sizes[enabled && (unsigned)mode<4 ? mode : 2];
}
typedef struct {
    double scale,artX,artY,textX,textY,font,seekX,timeY,length,buttonY,spacing;
} CCPMusicValues;
typedef struct {
    double coverX,coverY,side,labelX,labelY,labelWidth,font;
    double seekX,seekY,length,timeY,buttonY,step,buttonSide,stackedTime;
} CCPMusicFrames;
static inline double CCPMLimit(double v,double low,double high) {
    return fmin(fmax(low,high),fmax(low,v));
}
// Wide displays may have 2-column tiles wider than 215 points.
static inline bool CCPMusicPortrait(double w,double h) {
    return h>=198 && h>=w*1.22;
}
// Coordinates are in points. The controls, seek hit target and record cover
// each have their own region. Re-fit to the actual cell, including landscape.
static inline CCPMusicFrames CCPMusicFit(double w,double h,CCPMusicValues v) {
    CCPMusicFrames a={0};
    if (!isfinite(w) || !isfinite(h) || w<104 || h<104) return a;
    bool portrait=CCPMusicPortrait(w,h), small=portrait || w<215;
    double mid=w*.5;
    a.buttonSide=fmin(44,fmin((w-6)/3,h*.27));
    double half=a.buttonSide*.5;
    double pad=small?12:16;
    a.step=CCPMLimit(small ? a.buttonSide+(v.spacing-12)*.20 : 44+v.spacing,
                     a.buttonSide,mid-half-2);
    double timeFloor=small ? (portrait?109:73) : 58;
    a.buttonY=CCPMLimit(h-(small?29:32)+v.buttonY,fmax(h*.65,half+timeFloor),h-half-2);
    double topOfButtons=a.buttonY-half;
    a.stackedTime=small;
    double baseY=small ? (portrait?h-94:h*.49) : fmin(106,h-67);
    double timeGap=small?16:0;
    a.seekY=CCPMLimit(baseY+v.timeY, fmin(fmax(h*.39,timeFloor-timeGap-14),topOfButtons-timeGap-14),topOfButtons-timeGap-14);
    a.timeY=a.seekY+timeGap;
    double reserve=small ? pad : 52;
    double track=fmax(1,(small?(w-2*pad)*.84:w-118)*v.length);
    if (!small && (track+2*fabs(v.seekX)>w-2*reserve) && topOfButtons>=74) {
        a.seekY=fmin(a.seekY,topOfButtons-30);
        a.stackedTime=1; a.timeY=a.seekY+16; reserve=pad;
    }
    a.length=CCPMLimit(track,18,w-2*reserve);
    a.seekX=CCPMLimit(mid+v.seekX,reserve+a.length/2,w-reserve-a.length/2);
    double zone=a.seekY-12;
    double top=fmin(9,zone*.10);
    double avail=zone-top;
    double split=portrait?fmax(32,avail*.31):0;
    a.side=CCPMLimit((portrait?99:small?55:64)*v.scale,12,
                     fmin(avail-split,portrait?w-2*pad:small?w*.39:w*.46));
    double center=portrait ? top+(avail-split)/2 : top+avail/2;
    a.coverX=CCPMLimit((portrait?mid:small?12+a.side/2:50)+v.artX,
                       7+a.side/2,(portrait?w-7:w-fmin(56,w*.27)-16)-a.side/2);
    a.coverY=CCPMLimit(center+v.artY,top+a.side/2,zone-split-a.side/2);
    double textTop=portrait?a.coverY+a.side/2+3:top;
    double textMin=portrait?8:a.coverX+a.side/2+(small?8:10);
    a.labelX=CCPMLimit((portrait?10:small?64:98)+v.textX,textMin,w-fmin(w*.25,51)-9);
    a.labelWidth=w-a.labelX-9;
    if (portrait) {
        double shift=CCPMLimit(v.textX,-(w-64)/2,(w-64)/2);
        a.labelWidth=w-16-2*fabs(shift);
        a.labelX=(w-a.labelWidth)/2+shift;
    }
    a.font=CCPMLimit(v.font,7,floor((zone-textTop-3)/2)/1.22-1e-6);
    double box=ceil(1.22*a.font)+1.5;
    a.labelY=CCPMLimit((textTop+zone)/2+v.textY,textTop+box,zone-box);
    return a;
}
