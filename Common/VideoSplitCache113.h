#pragma once
#import "VideoCache.h"
#import "ConnectionTile.h"
#include "VideoSplit113.h"

#define CCVSmall113 @"connection-square-v113.mp4"
#define CCVWide113 @"connection-wide-v113.mp4"
#define CCVWork113 @".connection-work-v113.mp4"
static inline NSString *CCVCacheName113(unsigned columns) {
    return columns==1?CCVSmall113:columns==2?CCVWide113:CCVTileName;
}
static inline unsigned CCVHidden114(NSDictionary *p) {
    if (!CCVSplitActive112(p)) return 0;
    CCPGrid grid=CCPGridForOptions(p);
    unsigned hidden=0;
    for (int k=0;k<CCPCount;k++) if (!grid.cell[k].w) hidden|=1u<<k;
    return hidden;
}
// A shared clip must keep its original aspect for differently shaped
// destinations. Reuse the standard cache and one decoder in that case.
static inline NSDictionary<NSString *,NSNumber *> *CCVProfiles113(NSDictionary *p) {
    if (!CCVSplitActive112(p)) return @{};
    CCPGrid grid=CCPGridForOptions(p);
    NSMutableDictionary *map=[NSMutableDictionary dictionary];
    for (int k=0;k<CCPCount;k++) {
        unsigned w=grid.cell[k].w;
        NSString *key=CCVSelection(p,CCVPart112(k));
        if (!key || !w) continue;
        NSNumber *prior=map[key];
        map[key]=prior && prior.unsignedIntValue!=w?@0:@(w);
    }
    if (map.count && CCVPlaybackEnabled(p)) {
        for (int i=0;i<CCVCount;i++) {
            if (CCVIsSplit112(i) || !CCVEnabled112(p,i)) continue;
            NSString *key=CCVSelection(p,i);
            if (key) [map removeObjectForKey:key];
        }
    }
    return [map copy];
}
