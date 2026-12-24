#import "CCPMCornerCache98.h"
#import "CCPrefs.h"

typedef void (^CCPMCornerReady98)(CCPMButtonArt *art);

@implementation CCPMCornerCache98
static NSString *selection;
static BOOL small;
static UIImage *firstFrame;
static CCPMButtonArt *warm;
static NSMutableArray<CCPMCornerReady98> *pending;
static NSUInteger generation;

+ (void)forget {
    ++generation;
    selection=nil;
    warm=nil;
    firstFrame=nil;
    // Old callers still receive their own completion, guarded by their
    // view's revision. They cannot publish into a newer cache entry.
    pending=nil;
}
+ (void)prime:(NSDictionary *)settings {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(),^{ [self prime:settings]; });
        return;
    }
    NSString *token=[settings[CCMaster] boolValue] && [settings[CCPMCornerEnabled] boolValue] ?
        CCPMArtToken(settings[CCPMCornerAsset]):nil;
    if (!token) { if (selection) [self forget]; return; }
    BOOL compact=CCPMPreferSmall(CCNumber(settings[CCPMCornerSize],50,1,300));
    if ([selection isEqual:token] && small==compact) return;
    [self loadCorner:token compact:compact completion:nil];
}
+ (UIImage *)poster:(NSString *)token {
    return [selection isEqual:token]?firstFrame:nil;
}
+ (void)loadCorner:(NSString *)token compact:(BOOL)compact completion:(CCPMCornerReady98)completion {
    static dispatch_once_t once;
    dispatch_once(&once,^{
        [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidReceiveMemoryWarningNotification
            object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note){ [CCPMCornerCache98 forget]; }];
    });
    if (![selection isEqual:token] || small!=compact) {
        [self forget];
        selection=[token copy];small=compact;
    }
    if (warm) { if (completion) completion(warm); return; }
    if (pending) { if (completion) [pending addObject:[completion copy]]; return; }
    NSMutableArray<CCPMCornerReady98> *jobs=[NSMutableArray new];
    pending=jobs;
    if (completion) [jobs addObject:[completion copy]];
    NSUInteger ticket=++generation;
    [CCPMButtonArt loadCorner:token compact:compact completion:^(CCPMButtonArt *art){
        if (generation==ticket) {
            pending=nil;
            warm=art;
            if (art.openingImage97) firstFrame=art.openingImage97;
            if (art) dispatch_after(dispatch_time(DISPATCH_TIME_NOW,6*NSEC_PER_SEC),dispatch_get_main_queue(),^{
                if (ticket==generation) warm=nil;
            });
        }
        for (CCPMCornerReady98 done in jobs) done(art);
    }];
}
@end
