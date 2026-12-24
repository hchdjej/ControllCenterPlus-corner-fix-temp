#pragma once
#import "CCPrefs.h"
#import "MusicGeometry.h"
#define CCPMusicIdentifier @"com.saoqiang.controllcenter.musicplus"
#define CCPMusicToggle @"ccbMusicLayoutEnabled"
#define CCPMusicMode @"ccbMusicLayoutMode"
static inline CCSize CCPMusicSize(NSDictionary *p) {
    return CCPMusicGrid([p[CCMaster] boolValue] && [p[CCPMusicToggle] boolValue],
        (int)CCNumber(p[CCPMusicMode],2,0,3));
}
static inline CCPMusicValues CCPMusicReadValues(NSDictionary *p) {
    if (![p[CCMaster] boolValue]) p=nil;
    #define M(name,def,low,high) CCNumber(p[@"ccbMusic" #name],def,low,high)
    return (CCPMusicValues){
        M(ArtworkScale,.8,.4,1.8),M(ArtworkOffsetX,0,-90,90),M(ArtworkOffsetY,0,-90,90),
        M(SongInfoOffsetX,0,-120,120),M(SongInfoOffsetY,0,-120,120),M(SongInfoFontSize,13,10,30),
        M(ProgressOffsetX,0,-120,120),M(TimeOffsetY,0,-120,120),M(ProgressTrackLength,1,.5,1.5),
        M(ControlsOffsetY,0,-120,120),M(ControlsSpacing,44,12,90)
    };
    #undef M
}
