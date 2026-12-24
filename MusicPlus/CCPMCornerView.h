#pragma once
#import "MusicArt.h"

@interface CCPMCornerView : UIImageView
- (void)configure:(NSDictionary *)prefs;
- (BOOL)usesModuleCorner96;
- (double)requestedSide97;
- (void)prepareFrames;
- (void)placeIn:(CGRect)bounds modules:(CGRect)modules presented:(BOOL)presented empty:(BOOL)empty;
- (void)checkAnimation;
- (void)endPresentation;
@end
