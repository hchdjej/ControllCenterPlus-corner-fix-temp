#pragma once
#include <stdbool.h>
// State boundaries match the compact iOS symbol fallback, including mute.
typedef enum {
    CCPMuted, CCPQuiet, CCPMedium, CCPLoud, CCPDim, CCPBright
} CCPLevelIcon;
static inline CCPLevelIcon CCPLevelState(bool brightness,int percent) {
    if (brightness) return percent<45?CCPDim:CCPBright;
    return percent<=0?CCPMuted:percent<34?CCPQuiet:percent<67?CCPMedium:CCPLoud;
}
#ifdef __OBJC__
static inline NSString *CCPLevelName(CCPLevelIcon state) {
    switch (state) {
        case CCPMuted:return @"speaker.slash.fill";
        case CCPQuiet:return @"speaker.wave.1.fill";
        case CCPMedium:return @"speaker.wave.2.fill";
        case CCPLoud:return @"speaker.wave.3.fill";
        case CCPDim:return @"sun.min.fill";
        case CCPBright:return @"sun.max.fill";
    }
    return nil;
}
#endif
static inline bool CCPNeedsForeground(bool wrapper,bool inClip,bool inMaterial,bool shared,
                                      bool missing,bool wasCovered) {
    return wrapper || inClip || inMaterial || shared || (missing && wasCovered);
}
typedef enum {CCPKeepNative, CCPMirrorCA, CCPShowPNG, CCPDrawSystem} CCPLevelSource;
static inline CCPLevelSource CCPChooseLevel(bool compact,bool covered,bool package,bool image) {
    if (!compact) return CCPKeepNative;
    if (package) return covered?CCPMirrorCA:CCPKeepNative;
    if (image) return CCPShowPNG;
    return covered?CCPDrawSystem:CCPKeepNative;
}
