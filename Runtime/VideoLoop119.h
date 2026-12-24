#pragma once
#import <AVFoundation/AVFoundation.h>

// One serial reader queue owns each store. The caller retains the normal
// playback clock and invokes complete only after the reader reaches EOF.
@interface CCVLoopStore119 : NSObject
+ (instancetype)storeForTrack:(AVAssetTrack *)track;
- (void)record:(CMSampleBufferRef)sample;
- (BOOL)complete;
- (CMSampleBufferRef)copyNext CF_RETURNS_RETAINED;
- (BOOL)beginning;
@end
