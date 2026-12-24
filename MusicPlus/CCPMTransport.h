#pragma once
#import "MusicTheme.h"
#import "MusicArt.h"
@interface CCPMTransport : UIControl
- (void)artworkScale:(CGFloat)scale offset:(CGFloat)x;
- (void)setPersonalArt:(CCPMButtonArt *)art animate:(BOOL)animate;
- (void)restorePersonalAnimation;
- (void)showPlaying:(BOOL)playing expanded:(BOOL)expanded;
- (void)refreshMountedIcon;
@end
