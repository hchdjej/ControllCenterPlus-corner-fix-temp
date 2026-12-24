#pragma once
#include "CCPMAlbumLayout76.h"

// The cover and its tap target keep their original dimensions. Only the
// drawing paths adapt to the space between the cover and nearby controls.
// Units are relative to a 64 pt cover, like FMAlbumGeometry.
typedef struct {
    double start,reach,progressOuter,peak;
} CCPMAlbumInk103;
static inline CCPMAlbumInk103 CCPMFitInk103(double side,double room,bool ring,
        bool progress,double width,double strength,double zoomStrength) {
    double peak=1+fmin(.22,.095*fmax(0,zoomStrength));
    double radius=side>0?fmax(32,room*64/side):32;
    peak=fmin(peak,radius/32);
    double budget=radius/peak;
    double outer=progress?(ring?FMAlbumGeometry(true,width).outer:32.75+width):0;
    double start=FMAlbumGeometry(progress,width).start,reach=1;
    if (ring) {
        // Leave 2.2 units for the round cap. In a tight tile draw along
        // the rim instead of forcing a smaller album into the same slot.
        double length=FMSpokeEnd(start,1,strength)-start;
        double usable=budget-2.2;
        double minimum=fmin(.78*length,4.5+.9*strength);
        start=fmin(start,usable-minimum);
        reach=fmin(1,(usable-start)/length);
        if (progress) outer=fmin(outer,start-3);
    } else if (progress) outer=fmin(outer,budget);
    return (CCPMAlbumInk103){start,reach,outer,peak};
}
