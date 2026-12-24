#pragma once
#import "CCPrefs.h"
#import "VideoPolicy.h"
#define CCVSplitGate112 @"ccbVideoSplitEnabled"
static inline BOOL CCVSplitActive112(NSDictionary *p) {
    return [p[CCMaster] boolValue] && [p[@"ccbConnectivitySplitEnabled"] boolValue] &&
           [p[CCVSplitGate112] boolValue];
}
#define CCVVideoMaster @"ccbVideoMasterEnabled"
// Playback and background preparation share both gates. Keep CCVSelection
// independent so disabling playback never changes library ownership.
static inline BOOL CCVPlaybackEnabled(NSDictionary *settings) {
    return [settings[CCMaster] boolValue] && [settings[CCVVideoMaster] boolValue];
}
static inline NSString *CCVKey(NSInteger slot,BOOL enabled) {
    return [NSString stringWithFormat:@"ccbVideo%02ld%@",(long)slot,enabled?@"Enabled":@"Asset"];
}
static inline BOOL CCVEnabled112(NSDictionary *p,int slot) {
    if (CCVIsSplit112(slot)) return CCVSplitActive112(p);
    return CCVPlaybackEnabled(p) && [p[CCVKey(slot,YES)] boolValue];
}
static inline NSString *CCVSystemKey112(int slot) {
    return [NSString stringWithFormat:@"ccbVideo%02dSystem",slot];
}
static inline NSString *CCVRoot(void) {
    return @"/var/mobile/Library/Application Support/ControllCenter Plus/Backgrounds";
}
static inline NSString *CCVID(id value) {
    if (![value isKindOfClass:NSString.class] || [value length]!=36) return nil;
    NSUUID *uuid=[[NSUUID alloc] initWithUUIDString:value];
    return [uuid.UUIDString isEqual:value]?value:nil;
}
static inline NSString *CCVDirectory(NSString *token) {
    return CCVID(token)?[CCVRoot() stringByAppendingPathComponent:token]:nil;
}
static inline NSURL *CCVURL(NSString *dir,NSString *name) {
    return dir?[NSURL fileURLWithPath:[dir stringByAppendingPathComponent:name]]:nil;
}
static inline NSString *CCVSelection(NSDictionary *p,NSInteger slot) {
    return CCVID(p[CCVKey(slot,NO)]);
}
