#pragma once
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "Display93.h"
// Ask for high refresh only for animations that are actually attached.
// The system remains in charge of the display and its energy policy.
static inline void CCPMAnimationRate93(CAAnimation *animation) {
    NSProcessInfo *power=NSProcessInfo.processInfo;
    unsigned fps=CCPDisplay84((int)UIScreen.mainScreen.maximumFramesPerSecond,
        power.lowPowerModeEnabled,power.thermalState>=NSProcessInfoThermalStateSerious);
    animation.preferredFrameRateRange=CAFrameRateRangeMake(CCPMMinimum93(fps),fps,fps);
}

// Use only for short, active gesture observers. Never poll the screen from
// a movie decoder or create a display link for an idle layer.
static inline void CCPTransitionRate114(CADisplayLink *link,UIScreen *screen,BOOL hot) {
    if (!link) return;
    screen=screen ?: UIScreen.mainScreen;
    NSProcessInfo *info=NSProcessInfo.processInfo;
    unsigned rate=CCPDisplay84((int)screen.maximumFramesPerSecond,info.lowPowerModeEnabled,
                                hot || info.thermalState>=NSProcessInfoThermalStateSerious);
    CAFrameRateRange range=CAFrameRateRangeMake(CCPMinimum114(rate,screen.isCaptured),rate,rate);
    if (!CAFrameRateRangeIsEqualToRange(link.preferredFrameRateRange,range))
        link.preferredFrameRateRange=range;
}
