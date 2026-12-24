#pragma once
#import <UIKit/UIKit.h>
#import "CCPMSpectrum.h"

@interface CCPMTrack : UIControl
@property(nonatomic) CGFloat progress;
@property(nonatomic) BOOL enlarged;
@property(nonatomic,readonly) BOOL dragging;
- (void)abortScrub;
@property(nonatomic,readonly) BOOL spectrumEnabled, particlesEnabled, spectrumSubmitted;
@property(nonatomic,readonly) CGFloat thumbDiameter;
@property(nonatomic,readonly) NSUInteger barCount;
@property(nonatomic,readonly) BOOL customSpectrum106;
- (void)setBandWidth106:(CGFloat)width offset:(CGFloat)offset;
- (void)setSpectrumHeight:(CGFloat)height gap:(CGFloat)gap;
- (void)reserveRing:(CCPMExclusion)ex center:(CGFloat)x length:(CGFloat)length badgeSide:(CGFloat)side;
- (void)setPaced:(BOOL)paced;
- (void)checkVisibleFlows;
- (void)restoreVisibleEffects;
- (void)configure:(NSDictionary *)settings artwork:(UIImage *)art;
- (void)setPresented:(BOOL)present playing:(BOOL)playing motion:(BOOL)motion;
- (void)stepAt:(CFTimeInterval)time levels:(const CGFloat *)levels count:(NSUInteger)count;
- (void)resetSong;
@end
