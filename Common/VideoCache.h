#pragma once
#import "VideoStore.h"
#import <notify.h>
#define CCVLegacyTile @"tile-v31.mp4"
#define CCVPreviousTile @"tile-v85.mp4"
#define CCVTileName @"tile-v86.mp4"
#define CCVTileWork @".tile-v86-work.mp4"
#define CCVTileReady "com.saoqiang.controllcenter.tile-ready.v31"
#define CCVTileMaxBytes (16LL*1024*1024)
// A cache never replaces the imported clip. Only consume a complete, local
// file at least as recent as the original, and validate its media separately.
static inline NSURL *CCVCheckedTile(NSString *directory,NSString *name) {
    if (!directory.length) return nil;
    NSFileManager *fm=NSFileManager.defaultManager;
    NSURL *url=CCVURL(directory,name);
    NSDictionary *small=[fm attributesOfItemAtPath:url.path error:nil];
    if (![small.fileType isEqual:NSFileTypeRegular] || !small.fileSize ||
        small.fileSize>CCVTileMaxBytes || !small.fileModificationDate) return nil;
    NSDictionary *source=[fm attributesOfItemAtPath:CCVURL(directory,@"clip.mp4").path error:nil];
    if (![source.fileType isEqual:NSFileTypeRegular] || !source.fileSize ||
        !source.fileModificationDate || [small.fileModificationDate compare:source.fileModificationDate]==NSOrderedAscending) return nil;
    return [fm isReadableFileAtPath:url.path]?url:nil;
}
static inline NSURL *CCVTileURL(NSString *directory) {
    return CCVCheckedTile(directory,CCVTileName);
}
// Keep existing selections playable while Settings prepares a sharper copy.
static inline NSURL *CCVPlaybackTile(NSString *directory) {
    return CCVTileURL(directory) ?: CCVCheckedTile(directory,CCVPreviousTile) ?: CCVCheckedTile(directory,CCVLegacyTile);
}
