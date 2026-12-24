#pragma once
#import <UIKit/UIKit.h>
@interface CCPMBackgroundView : UIView
@property(nonatomic,copy) void (^onDisplay)(BOOL);
- (void)configureToken:(NSString *)token hideForSong:(BOOL)hide;
- (void)present:(BOOL)visible hasSong:(BOOL)song;
- (void)checkPlayback;
- (void)invalidate;
@end
