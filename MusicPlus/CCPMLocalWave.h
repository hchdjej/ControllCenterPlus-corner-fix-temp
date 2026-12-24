#pragma once
#import <Foundation/Foundation.h>
#import "../Audio/CCPMMeasured.h"
// Main queue only. No extra timer or notification transport.
@interface CCPMLocalWave : NSObject
- (CCPMLocalProfile *)readAt:(uint64_t)now paced:(BOOL)paced;
- (BOOL)available;
- (BOOL)isNativeFrame:(const CCPMLocalProfile *)p;
- (void)resumeProbeAt:(uint64_t)now;
- (void)stop;
@end
