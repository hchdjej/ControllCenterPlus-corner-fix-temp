#pragma once
#include <math.h>
#include "Pulse105.h"

// Preferences are percentages or point offsets. No layout value is fed back
// to the rail, artwork, labels, or the audio analysis.
enum { FXWidth110, FXHeight110, FXX110, FXY110, FXGain110, FXSpeed110, FXCount110 };
typedef struct { int base,low,high,step; } CCFXRange110;
static const CCFXRange110 CCFXRanges110[FXCount110]={
    {100,50,200,5}, {100,50,300,5}, {0,-120,120,1}, {0,-120,120,1},
    {100,10,300,5}, {100,50,200,5}
};
static const CCFXRange110 CCZoomRange110={100,50,200,5};
typedef struct { double width,height,x,y,gain,speed; } CCFX110;
static inline CCFX110 CCFXValues110(const double v[FXCount110]) {
    return (CCFX110){v[0]/100,v[1]/100,v[2],v[3],v[4]/100,v[5]/100};
}
static inline CCFX110 CCFXDefault110(void) {
    return (CCFX110){1,1,0,0,1,1};
}
// Preserve small changes at strong input instead of flattening all peaks.
static inline double CCDrive110(double value,double gain) {
    return gain<=1 ? value*gain : value*gain/(1+(gain-1)*value);
}
static inline void CCAmplify110(CCPulse105 *beat,double *out,const double *in,unsigned n,double gain) {
    beat->kick=CCDrive110(beat->kick,gain);
    beat->snap=CCDrive110(beat->snap,gain);
    for (unsigned i=0;i<3;i++) beat->amplitude[i]=CCDrive110(beat->amplitude[i],gain);
    for (unsigned i=0;i<n;i++) out[i]=2+30*CCDrive110((in[i]-2)/30,gain);
}
// Even a fully saturated hit can grow at high gain. Stretch only during
// the transient; the baseline, centre and hit target remain unchanged.
static inline double CCBeatHeight110(double gain,const CCPulse105 *s) {
    return gain<=1 ? 1 : 1+.20*(gain-1)*fmax(s->kick,.65*s->snap);
}
// Limit backing-store growth on large artwork. Both orbit faces share
// the same scale and centre, even when a frame is deferred.
typedef struct { double canvas,transform; } CCZoom110;
static inline CCZoom110 CCZoomFit110(double zoom,double room) {
    double canvas=fmin(zoom,fmax(1,fmin(1.35,128/fmax(1,room))));
    return (CCZoom110){canvas,zoom/canvas};
}
#ifdef __OBJC__
#import "CCPrefs.h"
static inline NSString *CCFXKey110(unsigned style,BOOL expanded,unsigned field) {
    static NSString *const names[]={@"Width",@"Height",@"X",@"Y",@"Gain",@"Speed"};
    return [NSString stringWithFormat:@"ccbMusicFX110%u%@%@",style,expanded?@"E":@"C",names[field]];
}
static inline NSString *CCZoomKey110(unsigned storedStyle,BOOL expanded) {
    return [NSString stringWithFormat:@"ccbMusicZoom110%u%@",storedStyle,expanded?@"E":@"C"];
}
static inline CCFX110 CCFXRead110(NSDictionary *p,unsigned style,BOOL expanded) {
    if (!style || style>5) return CCFXDefault110();
    double v[FXCount110];
    for (unsigned i=0;i<FXCount110;i++) {
        CCFXRange110 r=CCFXRanges110[i];
        v[i]=CCNumber(p[CCFXKey110(style,expanded,i)],r.base,r.low,r.high);
    }
    return CCFXValues110(v);
}
#endif
