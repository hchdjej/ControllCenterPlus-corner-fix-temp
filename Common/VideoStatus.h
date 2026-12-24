#pragma once
#include "VideoPolicy.h"
// One transient 4-bit result per slot. No media identifiers or usage log.
typedef enum {
    CCVNoResult,CCVWaiting,CCVNoHost,CCVPhoto,CCVTooHot,CCVReduced,
    CCVNeedsTile,CCVBadFile,CCVSmallFrames,CCVFullFrames,CCVBlocked,CCVSourceLimit114
} CCVSlotState;
static inline uint64_t CCVSetCode(uint64_t bits,int i,CCVSlotState state) {
    if ((unsigned)i>=16) return bits;
    return (bits & ~(UINT64_C(15)<<(4*i))) | ((uint64_t)(state&15)<<(4*i));
}
static inline CCVSlotState CCVGetCode(uint64_t bits,int i) {
    return (unsigned)i<16?(CCVSlotState)((bits>>(4*i))&15):CCVNoResult;
}
enum {CCVPages112=(CCVCount+15)/16};
static inline CCVSlotState CCVCode112(const uint64_t *pages,int slot) {
    return (unsigned)slot<CCVCount?CCVGetCode(pages[slot/16],slot%16):CCVNoResult;
}
#ifdef __OBJC__
#import <notify.h>
static inline int CCVStatusToken(int page) {
    static dispatch_once_t once;static int t[CCVPages112];
    dispatch_once(&once,^{
        for (int i=0;i<CCVPages112;i++) {
            NSString *key=i?[NSString stringWithFormat:@"com.saoqiang.controllcenter.tiles.v112.%d",i]:
                @"com.saoqiang.controllcenter.tiles.v31";
            if (notify_register_check(key.UTF8String,&t[i])!=NOTIFY_STATUS_OK) t[i]=-1;
        }
    });
    return (unsigned)page<CCVPages112?t[page]:-1;
}
static inline CCVSlotState CCVReadCode(int slot) {
    if ((unsigned)slot>=CCVCount) return CCVNoResult;
    int t=CCVStatusToken(slot/16);uint64_t bits=0;
    return t>=0 && notify_get_state(t,&bits)==NOTIFY_STATUS_OK?CCVGetCode(bits,slot%16):CCVNoResult;
}
static inline void CCVPublishCodes(int page,uint64_t bits) {
    int t=CCVStatusToken(page);
    if (t>=0) (void)notify_set_state(t,bits);
}
#endif
