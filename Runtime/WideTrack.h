#pragma once
#import <UIKit/UIKit.h>

// Returns YES only after a real level control has been bound.
BOOL CCConfigureWideTrack(UIView *slider,BOOL enabled,double level);
BOOL CCWideNeedsSymbol(UIView *slider);
BOOL CCWideGlyphClipped(UIView *slider);
BOOL CCWideIsTracking(UIView *slider);
void CCWideValueChanged(UIView *slider,double level);
BOOL CCHasWideTrack(UIView *slider);
NSArray *CCWideBlockingGestures(UIView *slider,NSArray *system);
UIView *CCWideFillView(UIView *slider);
void CCWideVideoBackground(UIView *fill,CALayer *background);
void CCWideVideoTint(UIView *fill,BOOL movie,BOOL expanded);
