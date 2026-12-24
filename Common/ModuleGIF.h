#pragma once
#import "CCPrefs.h"
#import "ModuleGIFPlayback.h"
#import <QuartzCore/QuartzCore.h>
static inline NSString *CCGIFKey(int slot, NSString *suffix) {
    return [NSString stringWithFormat:@"ccbModuleGIF%d%@",slot,suffix];
}
#import "ModuleGIFSwitches.h"
static inline NSString *CCGIFVariant(int slot,int mode,NSString *field) {
    if (mode>=CCGIFRightDefault) {
        NSString *prefix=mode==CCGIFRightOn?@"RightOn":mode==CCGIFRightOff?@"RightOff":@"Right";
        return CCGIFKey(slot,[prefix stringByAppendingString:field]);
    }
    if (!mode) return CCGIFKey(slot,field);
    return CCGIFKey(slot,[(mode==1?@"On":@"Off") stringByAppendingString:field]);
}
static inline NSString *CCGIFToken(id token) {
    if (![token isKindOfClass:NSString.class] || [token length]!=36) return nil;
    return [[[NSUUID alloc] initWithUUIDString:token].UUIDString isEqual:token]?token:nil;
}
static inline NSURL *CCGIFRoot(void) {
    return [NSURL fileURLWithPath:@"/var/mobile/Library/Application Support/ControllCenter Plus/ModuleGIF" isDirectory:YES];
}
static inline NSURL *CCGIFURL(NSString *token) {
    return CCGIFToken(token)?[CCGIFRoot() URLByAppendingPathComponent:token isDirectory:YES]:nil;
}
static inline CGRect CCGIFRect(CGSize size,CGRect anchor,double scale,double x,double y) {
    CCGIFBox a=CCGIFPlace(size.width,size.height,CGRectGetMidX(anchor),CGRectGetMidY(anchor),
                          MIN(anchor.size.width,anchor.size.height),scale,x,y);
    CGFloat px=UIScreen.mainScreen.scale ?: 1;
    CGFloat d=MAX(1,round(a.side*px))/px;
    return CGRectMake(round(a.x*px)/px,round(a.y*px)/px,d,d);
}
static inline CCGIFProfile CCGIFCurrentProfile(BOOL visible) {
    if (!visible) return CCGIFStill;
    NSProcessInfo *info=NSProcessInfo.processInfo;
    return CCGIFChooseProfile(visible,UIAccessibilityIsReduceMotionEnabled(),
        info.thermalState>=NSProcessInfoThermalStateSerious);
}
@interface CCPModuleRead : NSObject
- (void)cancel;
@end
@interface CCPModuleFrames : NSObject
@property(nonatomic,readonly) UIImage *poster;
@property(nonatomic,readonly) NSUInteger storageBytes;
// On dismissal only. Keys are immutable library UUIDs, values are already
// loaded frames. An empty selection drops the previous handoff.
+ (void)park119:(NSDictionary<NSString *,CCPModuleFrames *> *)items;
+ (CCPModuleRead *)load:(NSString *)token completion:(void(^)(CCPModuleFrames *frames))completion;
// Same lifecycle as load:. A nil result also means that the optional
// read would exceed the budget. Use load: once the GIF is requested.
+ (CCPModuleRead *)prefetch:(NSString *)token completion:(void(^)(CCPModuleFrames *frames))completion;
- (instancetype)initWithBytes:(NSData *)data;
@property(nonatomic,readonly) CGImageRef layerImage;
- (void)display:(CALayer *)layer profile:(CCGIFProfile)profile epoch:(CFTimeInterval)epoch;
@end
