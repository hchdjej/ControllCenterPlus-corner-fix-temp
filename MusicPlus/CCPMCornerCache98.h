#pragma once
#import "MusicArt.h"

// One selected GIF, shared between the size probe and any replacement panels.
// The view keeps its own visible frames. This cache never owns a view.
@interface CCPMCornerCache98 : NSObject
+ (void)prime:(NSDictionary *)settings;
+ (UIImage *)poster:(NSString *)token;
+ (void)loadCorner:(NSString *)token compact:(BOOL)compact completion:(void (^)(CCPMButtonArt *art))completion;
@end
