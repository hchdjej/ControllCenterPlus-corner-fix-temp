#pragma once
#import "Runtime.h"
// For a slider supplied as a single opaque surface. Native hit tests,
// events and accessibility always remain with the original control.
@interface CCPVolumeFace : UIView
@property(nonatomic) BOOL brightness;
@property(nonatomic) BOOL holdPresentation;
- (BOOL)connectTrack:(UIView *)track expanded:(BOOL)expanded;
- (void)updateLevel;
- (void)refreshArtwork;
- (void)disconnect;
@end
BOOL CCVolumeTrackExpanded(UIView *slider);
BOOL CCVolumeTrackDragging(UIView *slider);
BOOL CCPSquareOnHost(UIView *host,UIView *track,BOOL expanded);
