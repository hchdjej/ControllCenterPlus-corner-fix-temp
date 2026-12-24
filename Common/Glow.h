#pragma once
#import "CCPrefs.h"
#import "GlowGeometry.h"
#import <QuartzCore/QuartzCore.h>
#define CCGEnabled @"ccbGlowEnabled"
#define CCGWidth @"ccbGlowThickness"
#define CCGStyle @"ccbGlowStyle"
static inline int CCGSelection(NSDictionary *p) {
    return CCGDecodeStyle(CCNumber(p[CCGStyle],0,-1,CCGStoredLimit));
}
static inline int CCGThickness(NSDictionary *p) {
    return CCGLevel(CCNumber(p[CCGWidth],CCGDefault,CCGMin,CCGMax));
}
// Returns YES when a clip has just been created.
// One cropped layer per real surface. Grouped rows use the same full
// dimensions and clock, but expose only their own vertical slice.
BOOL CCGAttach(UIView *view,CGRect b,CGSize full,CGFloat top,CGFloat radius,int level,double phase,BOOL continuous,int style);
// Only called inside a shared transaction with implicit actions disabled.
void CCGSetPresentation(UIView *view,double target,double seconds);
void CCGCaptureChanged(UIView *view,BOOL captured);
void CCGRemove(UIView *view);
void CCGResolveContour(CCGTrack *p,CCGArc *storage);
void CCGNativeRim(CALayer *parent,CALayer *surface,CGFloat width,UIColor *color,CGFloat scale);

void CCGDropContourCache(void);
void CCGDropPatternCaches(void);
void CCPGlowDropCaches(void);
void CCGSetThermal(UIView *view,BOOL hot,CFTimeInterval now);
