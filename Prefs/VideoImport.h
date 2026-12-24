#pragma once
#import "MusicBackgroundStore.h"
typedef void (^CCVCompletion)(NSString *token);
@interface CCVImportTask : NSObject
@property(nonatomic) BOOL musicLibrary;
- (void)cancel;
- (void)start:(NSItemProvider *)provider done:(CCVCompletion)done;
@end
NSArray *CCVLibrary(BOOL music);
NSString *CCVTitle(NSString *name,BOOL movie);
void CCVPrepareSelectedTiles(NSDictionary *settings);
void CCVSetTilesPaused(BOOL paused);
#define CCVTileActivity @"CCPlusTileActivity"
BOOL CCVPreparingTiles(void);
typedef NS_ENUM(NSInteger, CCVTileState114) {
    CCVTUnknown,CCVTQueued,CCVTRunning,CCVTReady,CCVTSmall,CCVTSpace,CCVTFailed,CCVTInvalid,CCVTPaused,
    CCVTSize,CCVTIncomplete,CCVTWrite
};
CCVTileState114 CCVTileStatus114(NSString *key);
