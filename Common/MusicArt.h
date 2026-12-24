#pragma once
#import "MusicMisc.h"
#import "CCPrefs.h"

#define CCPMHideIdle @"ccbMusicHideIdle"
#define CCPMHideMode @"ccbMusicIdleMode"
#define CCPMCustomButtons @"ccbMusicCustomButtons"

NSString *CCPMArtKey(CCPMArtSlot slot);
NSString *CCPMArtToken(id value);
NSURL *CCPMArtFolder(void);
NSURL *CCPMArtURL(NSString *token);

@interface CCPMButtonArt : NSObject
@property(nonatomic,readonly) BOOL animated;
@property(nonatomic,readonly,strong) UIImage *poster;
@property(nonatomic,readonly,strong) UIImage *openingImage97;
+ (void)loadToken:(NSString *)token completion:(void (^)(CCPMButtonArt *art))completion;
- (void)applyTo:(UIImageView *)view animate:(BOOL)animate;
+ (void)loadCover94:(NSString *)token completion:(void (^)(CCPMButtonArt *art))completion;
+ (void)loadPoster94:(NSString *)token completion:(void (^)(CCPMButtonArt *art))completion;
+ (void)loadCornerIcon:(NSString *)token completion:(void (^)(CCPMButtonArt *art))completion;
+ (void)loadCorner:(NSString *)token compact:(BOOL)compact completion:(void (^)(CCPMButtonArt *art))completion;
- (void)showCaptureFrame96:(UIImageView *)view elapsed:(double)elapsed rate:(unsigned)rate;
- (void)showCorner:(UIImageView *)view rate:(unsigned)rate;
+ (void)stopOn:(UIImageView *)view;
@end

#import "CornerGIF.h"
#define CCPMCornerEnabled @"ccbMusicCornerGIFEnabled"
#define CCPMCornerAsset @"ccbMusicCornerGIFAsset"
#define CCPMCornerSize @"ccbMusicCornerGIFSize"
#define CCPMCornerX @"ccbMusicCornerGIFOffsetX"
#define CCPMCornerY @"ccbMusicCornerGIFOffsetY"
NSURL *CCPMCornerURL(NSString *token);

#define CCPMCover94 @"ccbMusicCover94"
#define CCPMManual98 @"ccbMusicCornerGIFManual98"
#define CCPMX95 @"ccbMusicCornerGIFPosition95X"
#define CCPMY95 @"ccbMusicCornerGIFPosition95Y"
static inline NSString *CCPMTransformKey(CCPMArtSlot slot,BOOL offset){
    NSArray *keys=offset?@[@"ccbMusicPreviousOffset94",@"ccbMusicPlayOffset94",@"ccbMusicPauseOffset94",@"ccbMusicNextOffset94"]:
        @[@"ccbMusicPreviousScale94",@"ccbMusicPlayScale94",@"ccbMusicPauseScale94",@"ccbMusicNextScale94"];
    return slot<CCPMArtCount?keys[slot]:nil;
}

static inline NSURL *CCPMCoverURL94(NSString *token){
    return [[CCPMCornerURL(token) URLByDeletingPathExtension] URLByAppendingPathExtension:@"mpcover"];
}
