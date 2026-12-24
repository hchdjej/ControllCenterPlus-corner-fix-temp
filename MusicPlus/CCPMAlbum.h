#pragma once
#import <UIKit/UIKit.h>
#import "AlbumSignal.h"
@class CCPMPlayback, CCPMTrack;
@interface CCPMAlbum : UIView
@property(nonatomic) CCPMSparkArea sparkArea;
@property(nonatomic,weak) CCPMTrack *track;
@property(nonatomic,weak) CCPMPlayback *player;
@property(nonatomic,readonly) BOOL roundArtwork;
@property(nonatomic,readonly) double rimMargin;
@property(nonatomic,readonly) UIImageView *imageView;
- (void)configure:(NSDictionary *)settings;
- (void)displayAt:(CGPoint)center side:(CGFloat)side room:(CGFloat)room
         expanded:(BOOL)large visible:(BOOL)visible playing:(BOOL)playing;
- (void)resetSong;
- (void)progress:(double)value;
- (void)beginPanelResize;
- (void)endPanelResize;
- (void)checkVisibleClock;
- (void)stop;
@end
