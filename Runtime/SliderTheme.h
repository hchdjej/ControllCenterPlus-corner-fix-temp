#pragma once
#import "Runtime.h"
#import "SliderThemePolicy.h"
NSUInteger CCLevelThemeGeneration(void);
UIImage *CCLevelThemeImage(CCPLevelIcon state);
NSString *CCLevelPackageState(UIView *source);
BOOL CCLevelThemePackage(id desc);
BOOL CCPIsThemePNG(UIImageView *view);
BOOL CCPIsThemeRoot(CALayer *layer);
void CCLevelThemeStateChanged(UIView *view);
void CCLevelThemeRefreshFaces(void);
BOOL CCVHoldVolumeArtwork(UIView *track);
void CCLevelQueueArtworkUpdate(UIView *track);
// Optional foreground decoration for a readout. Does not move the native
// package, change the track value, or forward touch events.
@interface CCPLevelArtwork : UIView
- (BOOL)displayTrack:(UIView *)track state:(CCPLevelIcon)state covered:(BOOL)covered;
- (BOOL)matchesArtworkForTrack:(UIView *)track;
- (void)clearArtwork;
@end
