#pragma once
#import <AVFoundation/AVFoundation.h>
// Main queue control. The sink and this object never own a playback session.
@interface CCPMFramePump : NSObject
@property(nonatomic,readonly) NSURL *url;
@property(nonatomic,readonly) double position;
@property(nonatomic,readonly) BOOL stalled;
- (instancetype)initWithURL:(NSURL *)url layer:(AVSampleBufferDisplayLayer *)layer
    queue:(dispatch_queue_t)queue offset:(double)seconds;
- (void)start:(void (^)(CCPMFramePump *pump,BOOL ok))event;
// Pause deliveries only during a short Control Center view transfer.
- (void)setDetached:(BOOL)detached;
- (void)stop;
@end
