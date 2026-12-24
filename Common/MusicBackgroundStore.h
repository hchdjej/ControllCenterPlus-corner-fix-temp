#pragma once
#import "VideoStore.h"
#define CCPMBGEnabled @"ccbMusicCustomBackgroundEnabled"
#define CCPMBGAsset @"ccbMusicBackgroundMaterial"
#define CCPMBGHide @"ccbMusicCustomBackgroundHideWhenPlaying"
// A private gallery. No entry in CCVCount, and no reference to a shared tile.
static inline NSString *CCPMediaRoot(BOOL music) {
    return music ? @"/var/mobile/Library/Application Support/ControllCenter Plus/MusicPlus/Backgrounds" : CCVRoot();
}
static inline NSString *CCPMediaDirectory(BOOL music, NSString *token) {
    return CCVID(token) ? [CCPMediaRoot(music) stringByAppendingPathComponent:token] : nil;
}
static inline NSString *CCPMediaKey(BOOL music,NSInteger slot) {
    return music ? CCPMBGAsset : CCVKey(slot,NO);
}
