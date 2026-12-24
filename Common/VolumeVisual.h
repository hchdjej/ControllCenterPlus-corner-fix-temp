#pragma once
#include "SliderLayout.h"
#include "VideoTint.h"

// A single translucent fill marks the level. Do not draw a separator on the movie.
typedef enum {CCVUnderlay, CCVNative, CCVWide, CCVFront} CCVolumePlane;
static inline CCVolumePlane CCVVolumePlane(bool wide,bool ordered,bool measured,bool requestFront) {
    if(wide && !requestFront) return CCVWide;
    if(ordered && !requestFront) return CCVNative;
    return measured?CCVFront:CCVUnderlay;
}
typedef struct {double opacity,shade;bool poster;} CCVolumePicture;
static inline CCVolumePicture CCVVolumePicture(bool bound,bool live) {
    return (CCVolumePicture){1.,.085,!bound || !live};
}
static inline bool CCVVolumeLive(bool rendering,bool failed,unsigned accepted) {
    return !failed && (rendering || accepted>=2);
}
static inline bool CCVVolumeOriginal(bool volume,bool shared,bool saving,bool hot) {
    return volume && !shared && !saving && !hot;
}
typedef struct {CCRect fill; double alpha; bool valid;} CCVolumeMeter;
static inline CCVolumeMeter CCVVolumeMeter(double width,double height,double scale,double value,bool wide,bool expanded) {
    CCVolumeMeter v={0};
    if(!isfinite(width)||!isfinite(height)||!isfinite(value)||width<2||height<2) return v;
    if(!isfinite(scale) || scale<1 || scale>4) scale=2;
    double length=wide?width:height;
    double extent=CCSliderClamp(value,0,1)*length;
    if(extent>0 && extent<length) extent=CCSliderClamp(round(extent*scale)/scale,0,length);
    v.fill=CCSliderFill(width,height,wide,extent/length);
    v.valid=true; v.alpha=CCVTintOpacity(expanded);
    return v;
}
