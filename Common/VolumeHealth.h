#pragma once
#import <notify.h>
// One ephemeral code. No media data, clip ID, route ID or event log.
typedef enum {
    CCVolumeUnknown, CCVolumeMissing, CCVolumeFile, CCVolumeStill,
    CCVolumeBudget, CCVolumePreparing, CCVolumeWide, CCVolumeNative,
    CCVolumeService, CCVolumeBlend, CCVolumeReaderError
} CCVolumeState;
#define CCVolumePreferTile @"ccbVideoVolumePreferTile"
#define CCVolumeStatusChannel "com.saoqiang.controllcenter.volume-health.v27"
static inline int CCVolumeToken(void) {
    static dispatch_once_t once;static int t=-1;
    dispatch_once(&once,^{
        if (notify_register_check(CCVolumeStatusChannel,&t)!=NOTIFY_STATUS_OK) t=-1;
    });
    return t;
}
static inline CCVolumeState CCVolumeRead(void) {
    uint64_t value=0;
    int token=CCVolumeToken();
    if (token<0 || notify_get_state(token,&value)!=NOTIFY_STATUS_OK ||
        value>CCVolumeReaderError) return CCVolumeUnknown;
    return (CCVolumeState)value;
}
static inline void CCVolumeWrite(CCVolumeState value) {
    int token=CCVolumeToken();
    if (token>=0) (void)notify_set_state(token,value);
}
